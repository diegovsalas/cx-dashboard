-- Reversa de 2026-12-02_cierre_completo.sql. No toca datos.
begin;
drop trigger if exists cx_regla_cierre_completo on legacy.tickets;
drop function if exists legacy.cx_validar_cierre_completo();
commit;
