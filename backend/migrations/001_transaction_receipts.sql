-- Jalankan SEKALI pada database sakuin_db, setelah backup. Tidak mengubah saldo/transaksi lama.
CREATE TABLE IF NOT EXISTS transaction_receipts (
  id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  workspace_id BIGINT UNSIGNED NOT NULL,
  transaction_id BIGINT UNSIGNED NOT NULL,
  cloudinary_public_id VARCHAR(255) NOT NULL,
  cloudinary_version BIGINT UNSIGNED NOT NULL,
  file_format VARCHAR(10) NOT NULL,
  ocr_text TEXT NULL,
  uploaded_by BIGINT UNSIGNED NOT NULL,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  UNIQUE KEY uq_transaction_receipt (transaction_id),
  KEY idx_receipt_workspace (workspace_id),
  CONSTRAINT fk_sakuin_receipt_transaction FOREIGN KEY (transaction_id) REFERENCES transactions(id) ON DELETE CASCADE,
  CONSTRAINT fk_sakuin_receipt_workspace FOREIGN KEY (workspace_id) REFERENCES workspaces(id) ON DELETE CASCADE,
  CONSTRAINT fk_sakuin_receipt_user FOREIGN KEY (uploaded_by) REFERENCES users(id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
