---
name: sql-optimization
description: PostgreSQL performance optimization, index design, and query tuning skill. Covers EXPLAIN (ANALYZE, BUFFERS) execution plan interpretation, partial and composite B-tree indexing, N+1 query elimination, concurrency/deadlock prevention in financial transactions, and connection pool sizing. Use when optimizing slow database queries or designing high-throughput relational schemas.
---

# SQL Optimization & PostgreSQL Performance Skill

Guía de ingeniería avanzada para la optimización de bases de datos relacionales PostgreSQL en aplicaciones de alta concurrencia y criticidad de datos.

## 1. Diagnóstico de Consultas Lentas con `EXPLAIN`

Antes de agregar índices a ciegas, analiza el plan de ejecución real:

```sql
EXPLAIN (ANALYZE, BUFFERS, COSTS, VERBOSE)
SELECT e.id, e.amount, e.category, e.date
FROM expenses e
WHERE e.family_id = 'd2526f72-1c2c-4212-b10c-6321a5072cd5'
  AND e.date >= '2026-11-01'
ORDER BY e.date DESC;
```

### Indicadores Clave en la Salida:
1. **`Seq Scan` (Escaneo secuencial) vs. `Index Scan` / `Bitmap Index Scan`:**
   * En tablas con miles de filas, un `Seq Scan` en consultas frecuentes indica la ausencia de un índice en las columnas del `WHERE`.
2. **`Buffers: shared hit` vs. `read`:**
   * `shared hit`: Los bloques se leyeron de memoria RAM (rápido).
   * `shared read`: El motor tuvo que ir al disco físico (lento).
3. **Tiempo de Ejecución (`Execution Time`):**
   * El objetivo en endpoints OLTP de CoParenting MX es mantener el tiempo de consulta por debajo de **10 ms**.

---

## 2. Estrategia de Índices Compuestos y Parciales

### A. Índices Compuestos para Filtro + Ordenación
Cuando una consulta filtra por `family_id` y ordena por fecha:
```sql
-- Índice óptimo que cubre tanto el filtro como el ordenamiento:
CREATE INDEX IF NOT EXISTS idx_expenses_family_date 
ON expenses (family_id, date DESC);
```

### B. Índices Parciales (Partial Indexes)
Si consultas con frecuencia únicamente registros activos:
```sql
-- Solo indexa miembros activos, reduciendo el tamaño del árbol B-Tree hasta un 70%:
CREATE INDEX IF NOT EXISTS idx_active_family_members 
ON family_members (family_id, user_id) 
WHERE is_active = true;
```

### C. Índices de Búsqueda Rápida para Invitaciones
```sql
CREATE UNIQUE INDEX IF NOT EXISTS idx_family_invites_code_active 
ON family_invites (code) 
WHERE consumed_at IS NULL AND expires_at > NOW();
```

---

## 3. Prevención de Consultas N+1

Nunca ejecutes consultas dentro de bucles en Node.js/TypeScript. Agrupa mediante subconsultas o funciones de agregación JSON de PostgreSQL:

```sql
-- Anti-patrón N+1: Buscar la familia y luego hacer 1 query por cada hijo y miembro
-- Patrón Óptimo: 1 sola consulta con json_agg
SELECT 
  f.id,
  f.name,
  COALESCE(json_agg(DISTINCT jsonb_build_object('id', c.id, 'name', c.name, 'birthDate', c.birth_date)) 
    FILTER (WHERE c.id IS NOT NULL), '[]') AS children,
  COALESCE(json_agg(DISTINCT jsonb_build_object('userId', fm.user_id, 'role', fm.role)) 
    FILTER (WHERE fm.user_id IS NOT NULL), '[]') AS members
FROM families f
LEFT JOIN children c ON c.family_id = f.id
LEFT JOIN family_members fm ON fm.family_id = f.id AND fm.is_active = true
WHERE f.id = $1
GROUP BY f.id, f.name;
```

---

## 4. Transacciones Concurrenciales y Prevención de Deadlocks

En operaciones de liquidación financiera o transferencias de saldo:
* **Orden Canónico de Bloqueos:** Siempre bloquear filas en el mismo orden ascendente de IDs (`SELECT ... WHERE id IN ($1, $2) ORDER BY id FOR UPDATE`).
* **Duración Mínima:** Nunca realizar llamadas de red externas (como APIs de pago o webhooks) dentro de un bloque `BEGIN ... COMMIT` de base de datos.
