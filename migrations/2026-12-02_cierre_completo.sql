-- Cierre completo · un ticket de CX no se cierra sin los datos que miden la gestión.
--   Incidencias: categoría de solución (estaba vacía en 115/115 cierres de nov-2026).
--   Cancelaciones: diagnóstico previo y oferta de retención (5/16 y 6/16 en nov-2026).
-- Mismo criterio que el bot (calidad_datos.validar_cierre_completo):
--   * solo canal CX (Aromatex conserva su flujo, igual que H13);
--   * solo al pasar de abierto a cerrado: el histórico no se bloquea para otras ediciones;
--   * no aplica al cierre desde Retención (cx.retencion_rpc = '1'), que valida su propio
--     árbol y guarda el detalle de ofertas en cx_retencion_casos / cx_retencion_acciones.
-- Reversa: 2026-12-02_cierre_completo_reversa.sql. Idempotente.
begin;

create or replace function legacy.cx_validar_cierre_completo() returns trigger
  language plpgsql set search_path = ''
as $$
declare falta text[] := '{}';
begin
  if coalesce(new.canal_origen, 'cx') <> 'cx'
     or lower(coalesce(new.estatus, '')) not in ('cerrado', 'resuelto', 'resuelta')
     or (tg_op = 'UPDATE' and lower(coalesce(old.estatus, '')) in ('cerrado', 'resuelto', 'resuelta', 'cancelado'))
     or coalesce(current_setting('cx.retencion_rpc', true), '') = '1' then
    return new;
  end if;
  if lower(coalesce(new.tipo, '')) like '%cancelac%' then
    if btrim(coalesce(new.diagnostico_previo_cancelacion, '')) = '' then falta := falta || 'el diagnóstico previo'::text; end if;
    if btrim(coalesce(new.oferta_retencion, '')) = '' then falta := falta || 'la oferta de retención'::text; end if;
    if cardinality(falta) > 0 then
      raise exception 'Para cerrar la cancelación registra %.', array_to_string(falta, ' y ')
        using errcode = 'check_violation';
    end if;
  elsif btrim(coalesce(new.categoria_solucion, '')) = '' then
    raise exception 'Para cerrar indica la categoría de solución.' using errcode = 'check_violation';
  end if;
  return new;
end $$;

drop trigger if exists cx_regla_cierre_completo on legacy.tickets;
create trigger cx_regla_cierre_completo before insert or update on legacy.tickets
  for each row execute function legacy.cx_validar_cierre_completo();

commit;
