-- Menyamakan kolom threads.comment_count dengan jumlah komentar sebenarnya
-- (komentar yang belum dihapus). Jalankan sekali; aman diulang.
UPDATE threads t
SET comment_count = (
  SELECT COUNT(*) FROM comments c
  WHERE c.thread_id = t.id AND c.is_deleted = 0
);
