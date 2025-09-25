-- Crear la BBDD
CREATE DATABASE Restaurante;

USE Restaurante;

-- Crear tabla de ventas
CREATE TABLE sales (
    customer_id VARCHAR(50),
    order_date DATE,
    product_id INT
);

INSERT INTO sales (customer_id, order_date, product_id) VALUES
('A', '2021-01-01', 1),
('A', '2021-01-01', 2),
('A', '2021-01-07', 2),
('A', '2021-01-10', 3),
('A', '2021-01-11', 3),
('A', '2021-01-11', 3),
('B', '2021-01-01', 2),
('B', '2021-01-02', 2),
('B', '2021-01-04', 1),
('B', '2021-01-11', 1),
('B', '2021-01-16', 3),
('B', '2021-02-01', 3),
('C', '2021-01-01', 3),
('C', '2021-01-01', 3),
('C', '2021-01-07', 3);

-- Crear tabla del menú
CREATE TABLE menu (
    product_id VARCHAR(50),
    product_name VARCHAR(100),
    price INT
);

INSERT INTO menu (product_id, product_name, price) VALUES
(1, 'sushi', 10),
(2, 'curry', 15),
(3, 'ramen', 12);

-- Crear tabla de miembros
CREATE TABLE members (
    customer_id VARCHAR(50),
    join_date DATE
);

INSERT INTO members (customer_id, join_date) VALUES
('A', '2021-01-07'),
('B', '2021-01-09');

-- Cantidad total que gastó cada cliente en el restaurante
SELECT 
    s.customer_id, 
    SUM(m.price) AS total_gastado
FROM sales s
JOIN menu m ON s.product_id = m.product_id
GROUP BY s.customer_id;

-- Cuántos días ha visitado cada cliente el restaurante
SELECT 
    customer_id, 
    COUNT(DISTINCT order_date) AS dias_visita
FROM sales
GROUP BY customer_id;

-- Primer artículo del menú comprado por cada cliente
SELECT 
    s.customer_id, 
    s.product_id, 
    m.product_name, 
    MIN(s.order_date) AS primer_compra_fecha
FROM sales s
JOIN menu m ON s.product_id = m.product_id
GROUP BY s.customer_id, s.product_id, m.product_name
HAVING MIN(s.order_date) = (
    SELECT MIN(order_date) 
    FROM sales 
    WHERE customer_id = s.customer_id
);

-- Artículo más comprado en el menú y cuántas veces lo compraron todos los clientes
SELECT 
    s.product_id, 
    m.product_name,
    COUNT(*) AS cantidad_total
FROM sales s
JOIN menu m ON s.product_id = m.product_id
GROUP BY s.product_id, m.product_name
ORDER BY cantidad_total DESC
LIMIT 1;

-- Artículo más popular para cada cliente (el que compró más veces)
WITH counts AS (
    SELECT 
        customer_id, 
        product_id, 
        COUNT(*) AS cantidad
    FROM sales
    GROUP BY customer_id, product_id
)
SELECT 
    c.customer_id, 
    c.product_id, 
    m.product_name, 
    c.cantidad
FROM counts c
JOIN menu m ON c.product_id = m.product_id
WHERE (c.customer_id, c.cantidad) IN (
    SELECT 
        customer_id, 
        MAX(cantidad) 
    FROM counts 
    GROUP BY customer_id
);

-- Artículo comprado primero por el cliente después de convertirse en miembro
SELECT 
    s.customer_id, 
    s.product_id, 
    m.product_name, 
    MIN(s.order_date) AS primer_compra_post_membresia
FROM sales s
JOIN members mem ON s.customer_id = mem.customer_id
JOIN menu m ON s.product_id = m.product_id
WHERE s.order_date >= mem.join_date
GROUP BY s.customer_id, s.product_id, m.product_name
HAVING MIN(s.order_date) = (
    SELECT MIN(order_date)
    FROM sales
    WHERE customer_id = s.customer_id
      AND order_date >= mem.join_date
);

-- Artículo comprado justo antes de que el cliente se convirtiera en miembro
SELECT 
    s.customer_id, 
    s.product_id, 
    m.product_name, 
    MAX(s.order_date) AS ultima_compra_pre_membresia
FROM sales s
JOIN members mem ON s.customer_id = mem.customer_id
JOIN menu m ON s.product_id = m.product_id
WHERE s.order_date < mem.join_date
GROUP BY s.customer_id, s.product_id, m.product_name
HAVING MAX(s.order_date) = (
    SELECT MAX(order_date)
    FROM sales
    WHERE customer_id = s.customer_id
      AND order_date < mem.join_date
);

-- Total de artículos y cantidad gastada por cada miembro antes de convertirse en miembro
SELECT 
    s.customer_id, 
    COUNT(*) AS total_articulos_pre_membresia,
    SUM(m.price) AS total_gastado_pre_membresia
FROM sales s
JOIN members mem ON s.customer_id = mem.customer_id
JOIN menu m ON s.product_id = m.product_id
WHERE s.order_date < mem.join_date
GROUP BY s.customer_id;

-- Puntos totales de cada cliente (solo miembros, $1 = 10 puntos, sushi 2x puntos) en órdenes iguales o posteriores a la fecha de membresía
SELECT 
    s.customer_id,
    SUM(
        CASE 
            WHEN m.product_name = 'sushi' THEN m.price * 10 * 2
            ELSE m.price * 10
        END
    ) AS puntos_totales
FROM sales s
JOIN members mem ON s.customer_id = mem.customer_id
JOIN menu m ON s.product_id = m.product_id
WHERE s.order_date >= mem.join_date
GROUP BY s.customer_id;

-- Puntos de clientes A y B a fines de enero con doble puntos la primera semana después de unirse (incluyendo fecha de ingreso)
SELECT 
    s.customer_id,
    SUM(
        CASE
            WHEN s.order_date BETWEEN mem.join_date AND DATE_ADD(mem.join_date, INTERVAL 6 DAY) THEN m.price * 10 * 2
            WHEN m.product_name = 'sushi' THEN m.price * 10 * 2
            ELSE m.price * 10
        END
    ) AS puntos_totales
FROM sales s
JOIN members mem ON s.customer_id = mem.customer_id
JOIN menu m ON s.product_id = m.product_id
WHERE s.customer_id IN ('A', 'B') 
  AND s.order_date >= mem.join_date
  AND s.order_date <= '2021-01-31'
GROUP BY s.customer_id;

-- Puntos de clientes A y B a fines de enero, con 20 puntos fijos para todas las órdenes en la primera semana post-membresía, luego puntos normales para sushi 2x y otros 10 pts por dólar
SELECT 
    s.customer_id,
    SUM(
        CASE
            WHEN s.order_date BETWEEN mem.join_date AND DATE_ADD(mem.join_date, INTERVAL 6 DAY) THEN 20
            WHEN m.product_name = 'sushi' THEN m.price * 10 * 2
            ELSE m.price * 10
        END
    ) AS puntos_totales
FROM sales s
JOIN members mem ON s.customer_id = mem.customer_id
JOIN menu m ON s.product_id = m.product_id
WHERE s.customer_id IN ('A', 'B')
  AND s.order_date >= mem.join_date
  AND s.order_date <= '2021-01-31'
GROUP BY s.customer_id;
