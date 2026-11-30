-- ============================================================
-- Plantigia — criação do schema no ADB
-- Executar UMA vez logado como ADMIN (Database Actions / SQL).
-- Troque a senha antes de executar e guarde-a no .env da API.
-- ============================================================

CREATE USER plantigia IDENTIFIED BY "TroqueEstaSenhaForte123";

GRANT CONNECT, RESOURCE TO plantigia;
GRANT DWROLE TO plantigia;

ALTER USER plantigia QUOTA UNLIMITED ON DATA;
