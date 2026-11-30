import { useMutation, useQuery, useQueryClient } from "@tanstack/react-query";
import { Loader2, Send } from "lucide-react";
import { useEffect, useState } from "react";
import { toast } from "sonner";

import { api, ApiError, type CorridaBackup } from "@/lib/api";
import { Badge } from "@/components/ui/badge";
import { Button } from "@/components/ui/button";
import {
  Dialog,
  DialogContent,
  DialogDescription,
  DialogHeader,
  DialogTitle,
} from "@/components/ui/dialog";
import { Input } from "@/components/ui/input";
import { Label } from "@/components/ui/label";
import { Skeleton } from "@/components/ui/skeleton";
import { Switch } from "@/components/ui/switch";

/** La misma regla que PKG_BACKUP_CTELL.casilla_valida: el backend decide igual. */
const CASILLA = /^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$/;

const mensaje = (error: unknown, fallback: string) =>
  error instanceof ApiError ? error.message : fallback;

/** ISO sin zona, en hora de Paraguay: `new Date` lo toma como local. */
function fechaHora(iso: string | null): string {
  if (!iso) return "—";
  return new Date(iso).toLocaleString("es-PY", { dateStyle: "short", timeStyle: "short" });
}

/** ESTADO no tiene CHECK: un valor desconocido se muestra tal cual. */
function BadgeEstado({ estado }: { estado: string }) {
  const variante =
    estado === "OK"
      ? "default"
      : estado === "EN CURSO"
        ? "secondary"
        : estado === "INTERRUMPIDA"
          ? "outline"
          : "destructive";
  return <Badge variant={variante}>{estado}</Badge>;
}

/**
 * Backup por correo: la copia diaria de las 03:00 y una copia en el momento.
 *
 * LA CASILLA ES DE ESA COPIA. Viene precargada con la guardada (la de las 03:00)
 * y cambiarla no la reemplaza: así se puede mandar una copia a otra casilla sin
 * desviar las de todas las noches.
 *
 * La copia corre en segundo plano y en tramos, y tarda minutos: el botón sólo la
 * arranca. Mientras corre, el estado se vuelve a pedir cada 15 segundos; que
 * llegó lo confirma el correo de resumen.
 */
export function BackupDialog({
  open,
  onOpenChange,
}: {
  open: boolean;
  onOpenChange: (open: boolean) => void;
}) {
  const queryClient = useQueryClient();
  const [correo, setCorreo] = useState("");

  const { data, error, isError, refetch } = useQuery({
    queryKey: ["backup-estado"],
    queryFn: () => api.backup.estado(),
    enabled: open,
    refetchInterval: (q) => (q.state.data?.corriendo === "S" ? 15_000 : false),
  });

  // Cada apertura empieza con la casilla guardada, no con la que se escribió la vez
  // anterior para una copia puntual.
  useEffect(() => {
    if (open) setCorreo(data?.destino ?? "");
  }, [open, data?.destino]);

  const lanzar = useMutation({
    mutationFn: () => api.backup.lanzar(correo.trim()),
    onSuccess: () => {
      toast.success(`Copia en marcha. El resumen llega a ${correo.trim()} cuando termine.`);
      void queryClient.invalidateQueries({ queryKey: ["backup-estado"] });
    },
    onError: (e) => toast.error(mensaje(e, "No se pudo iniciar la copia")),
  });

  const activarJob = useMutation({
    mutationFn: (activo: boolean) => api.backup.activarJob(activo ? "S" : "N"),
    onSuccess: (_r, activo) => {
      toast.success(activo ? "Copia diaria encendida" : "Copia diaria apagada");
      void queryClient.invalidateQueries({ queryKey: ["backup-estado"] });
    },
    onError: (e) => toast.error(mensaje(e, "No se pudo cambiar la copia diaria")),
  });

  const casillaOk = CASILLA.test(correo.trim());
  const corriendo = data?.corriendo === "S";

  return (
    <Dialog open={open} onOpenChange={onOpenChange}>
      <DialogContent className="max-h-[90vh] overflow-y-auto sm:max-w-lg">
        <DialogHeader>
          <DialogTitle>Backup</DialogTitle>
          <DialogDescription>
            Copia completa de la base, en archivos .sql comprimidos, enviada por correo.
          </DialogDescription>
        </DialogHeader>

        {isError ? (
          <div className="space-y-3 rounded-xl border border-destructive/40 p-4 text-sm">
            <p className="text-destructive">{mensaje(error, "No se pudo leer el estado.")}</p>
            <Button variant="outline" size="sm" onClick={() => void refetch()}>
              Reintentar
            </Button>
          </div>
        ) : !data ? (
          <div className="space-y-3">
            <Skeleton className="h-16 w-full rounded-xl" />
            <Skeleton className="h-24 w-full rounded-xl" />
          </div>
        ) : (
          <div className="space-y-5">
            {/* Copia diaria */}
            <div className="flex items-start justify-between gap-4 rounded-xl border border-border p-4">
              <div className="min-w-0">
                <Label htmlFor="backup-diario" className="text-sm font-semibold">
                  Copia diaria a las 03:00
                </Label>
                <p className="mt-1 text-xs text-muted-foreground">
                  {data.jobExiste === "N"
                    ? "No está instalada: hay que ejecutar db/backup.sql."
                    : data.jobActivo === "S"
                      ? `Próxima: ${fechaHora(data.proximaCorrida)}, a ${data.destino ?? "— (falta la casilla)"}.`
                      : "Apagada: no se hace ninguna copia automática."}
                </p>
              </div>
              <Switch
                id="backup-diario"
                checked={data.jobActivo === "S"}
                disabled={data.jobExiste === "N" || activarJob.isPending}
                onCheckedChange={(v) => activarJob.mutate(v)}
              />
            </div>

            {/* Copia ahora */}
            <form
              className="space-y-3 rounded-xl border border-border p-4"
              onSubmit={(e) => {
                e.preventDefault();
                if (casillaOk && !corriendo) lanzar.mutate();
              }}
            >
              <div className="space-y-1.5">
                <Label htmlFor="backup-correo" className="text-sm font-semibold">
                  Hacer una copia ahora
                </Label>
                <Input
                  id="backup-correo"
                  type="email"
                  inputMode="email"
                  autoComplete="email"
                  placeholder="casilla@ejemplo.com"
                  value={correo}
                  onChange={(e) => setCorreo(e.target.value)}
                  className="rounded-xl"
                />
                <p className="text-xs text-muted-foreground">
                  Va sólo a esta casilla y sólo esta vez: la de la copia diaria no cambia. Lleva
                  clientes, precios y correos sin cifrar, así que tiene que ser una casilla de
                  confianza.
                </p>
              </div>
              <Button
                type="submit"
                disabled={!casillaOk || corriendo || lanzar.isPending}
                className="w-full rounded-xl sm:w-auto"
              >
                {lanzar.isPending || corriendo ? (
                  <Loader2 className="size-4 animate-spin" />
                ) : (
                  <Send className="size-4" />
                )}
                {corriendo ? "Hay una copia en curso" : "Enviar copia"}
              </Button>
            </form>

            {/* Últimas corridas */}
            <div className="space-y-2">
              <p className="text-sm font-semibold text-foreground">Últimas copias</p>
              {data.corridas.length === 0 ? (
                <p className="text-xs text-muted-foreground">Todavía no se hizo ninguna copia.</p>
              ) : (
                <ul className="divide-y divide-border rounded-xl border border-border">
                  {data.corridas.map((c: CorridaBackup) => (
                    <li key={c.id} className="space-y-1 p-3 text-xs">
                      <div className="flex flex-wrap items-center justify-between gap-2">
                        <span className="font-medium text-foreground">{fechaHora(c.inicio)}</span>
                        <BadgeEstado estado={c.estado} />
                      </div>
                      <p className="text-muted-foreground">
                        {c.enviado === "N" ? "Sólo medición, sin enviar" : (c.destino ?? "—")}
                        {c.partes != null && ` · ${c.partes} partes`}
                        {!!c.errores && ` · ${c.errores} errores`}
                      </p>
                      {c.estado === "EN CURSO" && c.paso && (
                        <p className="text-muted-foreground">{c.paso}</p>
                      )}
                    </li>
                  ))}
                </ul>
              )}
            </div>
          </div>
        )}
      </DialogContent>
    </Dialog>
  );
}
