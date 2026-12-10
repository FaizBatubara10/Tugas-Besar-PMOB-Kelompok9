-- Utas boleh dibuat tanpa komunitas (utas umum).
-- Jalankan SEKALI pada database yang sudah ada (data tidak hilang):
--   mysql -u root -p NAMA_DATABASE < src/database/migrations/001_optional_thread_community.sql
-- atau tempel isinya di MySQL Workbench / phpMyAdmin setelah memilih database.

ALTER TABLE threads MODIFY community_id CHAR(36) NULL;
ALTER TABLE reports MODIFY community_id CHAR(36) NULL;
