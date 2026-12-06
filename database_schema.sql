pos_productspos_products

-- ============================================================
-- 14. TABLA: pos_products (Productos/Servicios para POS)
-- ============================================================
CREATE TABLE IF NOT EXISTS `pos_products` (
    productId INT AUTO_INCREMENT PRIMARY KEY COMMENT 'Identificador único',
    name VARCHAR(200) NOT NULL COMMENT 'Nombre del producto o servicio',
    description TEXT COMMENT 'Descripción',
    price DECIMAL(10, 2) NOT NULL DEFAULT 0.00 COMMENT 'Precio de venta',
    type ENUM('product', 'service') DEFAULT 'product' COMMENT 'Tipo: producto fisico o servicio',
    category VARCHAR(100) DEFAULT 'General' COMMENT 'Categoría',
    barcode VARCHAR(100) COMMENT 'Código de barras',
    stock INT DEFAULT 0 COMMENT 'Cantidad en inventario',
    isActive TINYINT(1) DEFAULT 1 COMMENT 'Activo/Inactivo',
    createdAt DATETIME DEFAULT CURRENT_TIMESTAMP COMMENT 'Fecha de creación',
    updatedAt DATETIME DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT 'Última actualización',
    INDEX idx_name (name),
    INDEX idx_category (category),
    INDEX idx_barcode (barcode),
    INDEX idx_isActive (isActive)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='Productos y servicios para el punto de venta';

-- ============================================================
-- 15. TABLA: pos_sales (Ventas POS)
-- ============================================================
CREATE TABLE IF NOT EXISTS `pos_sales` (
    saleId INT AUTO_INCREMENT PRIMARY KEY COMMENT 'Identificador único',
    invoiceNumber VARCHAR(50) UNIQUE COMMENT 'Número de factura',
    receiptNumber VARCHAR(50) COMMENT 'Número de recibo',
    clientId VARCHAR(36) NULL COMMENT 'ID del cliente (opcional)',
    clientName VARCHAR(200) COMMENT 'Nombre del cliente (copia)',
    subtotal DECIMAL(10, 2) DEFAULT 0.00 COMMENT 'Subtotal',
    discount DECIMAL(10, 2) DEFAULT 0.00 COMMENT 'Descuento',
    total DECIMAL(10, 2) DEFAULT 0.00 COMMENT 'Total',
    paymentMethod VARCHAR(50) COMMENT 'Método de pago (cash, card, transfer, balance)',
    paymentReference VARCHAR(100) COMMENT 'Referencia de pago',
    status ENUM('completed', 'cancelled', 'refunded') DEFAULT 'completed' COMMENT 'Estado',
    createdAt DATETIME DEFAULT CURRENT_TIMESTAMP COMMENT 'Fecha de creación',
    FOREIGN KEY (clientId) REFERENCES clients(clientId) ON DELETE SET NULL,
    INDEX idx_invoiceNumber (invoiceNumber),
    INDEX idx_clientId (clientId),
    INDEX idx_createdAt (createdAt),
    INDEX idx_status (status)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='Ventas realizadas desde el POS';

-- ============================================================
-- 16. TABLA: pos_sale_items (Detalle de ventas POS)
-- ============================================================
CREATE TABLE IF NOT EXISTS `pos_sale_items` (
    saleItemId INT AUTO_INCREMENT PRIMARY KEY COMMENT 'Identificador único',
    saleId INT NOT NULL COMMENT 'ID de la venta',
    productId INT NULL COMMENT 'ID del producto',
    productName VARCHAR(200) NOT NULL COMMENT 'Nombre del producto al momento de la venta',
    quantity DECIMAL(10, 2) NOT NULL DEFAULT 1 COMMENT 'Cantidad',
    unitPrice DECIMAL(10, 2) NOT NULL COMMENT 'Precio unitario',
    subtotal DECIMAL(10, 2) GENERATED ALWAYS AS (quantity * unitPrice) STORED COMMENT 'Subtotal',
    createdAt DATETIME DEFAULT CURRENT_TIMESTAMP COMMENT 'Fecha de creación',
    FOREIGN KEY (saleId) REFERENCES pos_sales(saleId) ON DELETE CASCADE,
    FOREIGN KEY (productId) REFERENCES pos_products(productId) ON DELETE SET NULL,
    INDEX idx_saleId (saleId),
    INDEX idx_productId (productId)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='Items de cada venta POS';

-- ============================================================
-- 17. TABLA: pos_payments (Pagos de ventas POS)
-- ============================================================
CREATE TABLE IF NOT EXISTS `pos_payments` (
    paymentId INT AUTO_INCREMENT PRIMARY KEY COMMENT 'Identificador único',
    saleId INT NOT NULL COMMENT 'ID de la venta',
    amount DECIMAL(10, 2) NOT NULL COMMENT 'Monto del pago',
    method VARCHAR(50) NOT NULL COMMENT 'Método (cash, card, transfer, balance)',
    reference VARCHAR(100) COMMENT 'Referencia (ej. últimos 4 dígitos tarjeta)',
    createdAt DATETIME DEFAULT CURRENT_TIMESTAMP COMMENT 'Fecha de creación',
    FOREIGN KEY (saleId) REFERENCES pos_sales(saleId) ON DELETE CASCADE,
    INDEX idx_saleId (saleId)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='Registro de pagos de ventas POS';

-- ============================================================
-- 18. TABLA: pos_client_balances (Saldos prepago de clientes)
-- ============================================================
CREATE TABLE IF NOT EXISTS `pos_client_balances` (
    balanceId INT AUTO_INCREMENT PRIMARY KEY COMMENT 'Identificador único',
    clientId VARCHAR(36) NOT NULL COMMENT 'ID del cliente',
    currentBalance DECIMAL(10, 2) DEFAULT 0.00 COMMENT 'Saldo actual disponible',
    createdAt DATETIME DEFAULT CURRENT_TIMESTAMP COMMENT 'Fecha de creación',
    updatedAt DATETIME DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT 'Última actualización',
    FOREIGN KEY (clientId) REFERENCES clients(clientId) ON DELETE CASCADE,
    INDEX idx_clientId (clientId)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='Saldos prepago de clientes';

-- ============================================================
-- 19. TABLA: pos_top_ups (Recargas de saldo prepago)
-- ============================================================
CREATE TABLE IF NOT EXISTS `pos_top_ups` (
    topUpId INT AUTO_INCREMENT PRIMARY KEY COMMENT 'Identificador único',
    clientId VARCHAR(36) NOT NULL COMMENT 'ID del cliente',
    clientName VARCHAR(200) COMMENT 'Nombre del cliente (copia)',
    amount DECIMAL(10, 2) NOT NULL COMMENT 'Monto recargado',
    paymentMethod VARCHAR(50) NOT NULL COMMENT 'Método de pago',
    reference VARCHAR(100) COMMENT 'Referencia',
    receiptNumber VARCHAR(50) COMMENT 'Número de recibo',
    createdAt DATETIME DEFAULT CURRENT_TIMESTAMP COMMENT 'Fecha de creación',
    FOREIGN KEY (clientId) REFERENCES clients(clientId) ON DELETE CASCADE,
    INDEX idx_clientId (clientId),
    INDEX idx_createdAt (createdAt)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='Historial de recargas de saldo prepago';

-- Insertar productos de ejemplo para POS
INSERT INTO `pos_products` (name, description, price, type, category, stock) VALUES 
('Diagnóstico General', 'Diagnóstico completo del equipo', 25.00, 'service', 'Servicios', 999),
('Limpieza Interna', 'Limpieza de componentes internos', 35.00, 'service', 'Servicios', 999),
('Instalación de Software', 'Instalación de sistema operativo o programas', 20.00, 'service', 'Servicios', 999),
('Cable HDMI 1.5m', 'Cable HDMI de alta velocidad', 8.00, 'product', 'Accesorios', 50),
('Cable USB-C', 'Cable USB tipo C para carga y datos', 6.00, 'product', 'Accesorios', 50),
('Mouse Óptico USB', 'Mouse óptico con cable USB', 12.00, 'product', 'Periféricos', 30),
('Teclado USB', 'Teclado multimedia USB estándar', 15.00, 'product', 'Periféricos', 25);

-- ============================================================
-- FIN DEL SCRIPT
-- ============================================================
