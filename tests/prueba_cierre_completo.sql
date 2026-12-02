-- Prueba de 2026-12-02_cierre_completo.sql. Todo en una transacción que se revierte.
begin;
create temp table r(caso text, ok boolean, msg text);
create or replace function pg_temp.probar(caso text, sql text) returns void language plpgsql as $$
begin execute sql; insert into r values (caso, true, '');
exception when check_violation then insert into r values (caso, false, sqlerrm); end $$;
insert into legacy.tickets (folio, telefono, nombre, empresa, zona, servicio, tipo, estatus, canal_origen) values
  ('ZC001','5200000000','P','Única','Centro','Aromatex','Falla en el equipo','En proceso','cx'),
  ('ZC002','5200000000','P','Única','Centro','Aromatex','Solicitud de Cancelación','En proceso','cx'),
  ('ZC003','5200000000','P','Única',null,'Aromatex','Falla en el equipo','En proceso','aromatex');
select pg_temp.probar('1 incidencia CX sin categoría de solución (falla)', $q$update legacy.tickets set estatus='Cerrado' where folio='ZC001'$q$);
select pg_temp.probar('2 incidencia CX con categoría (pasa)', $q$update legacy.tickets set estatus='Cerrado', categoria_solucion='Manipulación Externa' where folio='ZC001'$q$);
select pg_temp.probar('3 ya cerrada: quitar categoría (pasa)', $q$update legacy.tickets set categoria_solucion=null where folio='ZC001'$q$);
select pg_temp.probar('4 cancelación sin diagnóstico ni oferta (falla)', $q$update legacy.tickets set estatus='Cerrado', status_cancelacion='Retenida' where folio='ZC002'$q$);
select pg_temp.probar('5 cancelación con diagnóstico, sin oferta (falla)', $q$update legacy.tickets set estatus='Cerrado', status_cancelacion='Retenida', diagnostico_previo_cancelacion='Revisé visitas' where folio='ZC002'$q$);
select pg_temp.probar('6 cierre desde Retención (RPC) sin esos campos (pasa)', $q$select set_config('cx.retencion_rpc','1',true); update legacy.tickets set estatus='Cerrado', status_cancelacion='Retenida' where folio='ZC002'; select set_config('cx.retencion_rpc','',true)$q$);
select pg_temp.probar('7 Aromatex sin categoría (pasa)', $q$update legacy.tickets set estatus='Cerrado' where folio='ZC003'$q$);
select pg_temp.probar('8 histórico cerrado sin categoría: editar otro campo (pasa)', $q$update legacy.tickets set prioridad=prioridad where folio=(select folio from legacy.tickets where estatus='Cerrado' and coalesce(categoria_solucion,'')='' and coalesce(canal_origen,'cx')='cx' and folio not like 'ZC%' limit 1)$q$);
select * from r order by caso; rollback;
