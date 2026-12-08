-- создать несколько хранимых процедур (PROCEDURE), 
-- в т.ч. для расчета описательной статистически (среднее, сумма, максимум, минимум) из таблицы и внести 
-- новую строку с текущей датой в новую таблицу

CREATE TABLE IF NOT EXISTS work_statistics (
  stat_id INT PRIMARY KEY AUTO_INCREMENT,
  calc_date DATE NOT NULL, -- текущая дата расчёта
  total_sum DECIMAL(12,2), -- сумма
  avg_cost DECIMAL(12,2), -- среднее
  max_cost DECIMAL(12,2), -- максимум
  min_cost DECIMAL(12,2), -- минимум
  works_count INT -- количество работ
);

-- Процедура 1. Расчёт описательной статистики + запись в новую таблицу
DELIMITER //

CREATE PROCEDURE calc_work_statistics()
BEGIN
  DECLARE v_sum DECIMAL(12,2);
  DECLARE v_avg DECIMAL(12,2);
  DECLARE v_max DECIMAL(12,2);
  DECLARE v_min DECIMAL(12,2);
  DECLARE v_count INT;

  -- считаем статистику по стоимости работ
  SELECT 
    SUM(work_cost),
    AVG(work_cost),
    MAX(work_cost),
    MIN(work_cost),
    COUNT(*)
  INTO v_sum, v_avg, v_max, v_min, v_count
  FROM work_executions;

  -- записываем результат в новую таблицу с текущей датой
  INSERT INTO work_statistics (calc_date, total_sum, avg_cost, max_cost, min_cost, works_count) --вставляет новую строку в таблицу статистики
  VALUES (CURDATE(), v_sum, v_avg, v_max, v_min, v_count);--CURDATE-текущая дата

  -- просто показываем, что получилось
  SELECT * FROM work_statistics ORDER BY calc_date DESC LIMIT 1;--последняя добавлеая запись 
END //

DELIMITER ;
CALL calc_work_statistics();

--Добавление новой работы 

DELIMITER //

CREATE PROCEDURE add_work_execution(
  IN p_request_id INT,
  IN p_equipment_id INT,
  IN p_completion_date DATE,
  IN p_description TEXT,
  IN p_cost DECIMAL(10,2),
  IN p_status_id INT
)
BEGIN
  INSERT INTO work_executions (
    request_id, equipment_id, actual_completion_date,
    work_description, work_cost, status_id
  )
  VALUES (
    p_request_id, p_equipment_id, p_completion_date,
    p_description, p_cost, p_status_id
  );

  SELECT 'Работа успешно добавлена' AS result;
END //

DELIMITER ;

CALL add_work_execution(400002, 500002, '2025-02-15', 'Дополнительная проверка', 1500.00, 1);

--Процедура 3. Изменение стоимости работы
DELIMITER //

CREATE PROCEDURE update_work_cost(
  IN p_request_id INT,
  IN p_equipment_id INT,
  IN p_new_cost DECIMAL(10,2)
)
BEGIN
  UPDATE work_executions
  SET work_cost = p_new_cost
  WHERE request_id = p_request_id AND equipment_id = p_equipment_id;

  SELECT 'Стоимость обновлена' AS result;
END //

DELIMITER ;

CALL update_work_cost(400001, 500006, 12000.00);

-- создать несколько функций (FUNCTION), 
-- в т.ч. для расчета количества позиций по какому-либо условию по любому столбцу, 
-- записать результат в локальную переменную и вернуть

--Функция 1. Подсчёт количества работ по условию (как в задании)

DELIMITER //

CREATE FUNCTION count_works_by_status(p_status_id INT)
RETURNS INT
DETERMINISTIC
BEGIN
  DECLARE v_count INT;

  SELECT COUNT(*) INTO v_count
  FROM work_executions
  WHERE status_id = p_status_id;

  RETURN v_count;
END //

DELIMITER ;

SELECT count_works_by_status(1) AS выполнено_без_замечаний;
SELECT count_works_by_status(2) AS выполнено_с_замечаниями;

--Функция 2. Средняя стоимость работ

DELIMITER //

CREATE FUNCTION get_avg_work_cost()
RETURNS DECIMAL(10,2)
DETERMINISTIC
BEGIN
  DECLARE v_avg DECIMAL(10,2);

  SELECT AVG(work_cost) INTO v_avg
  FROM work_executions;

  RETURN IFNULL(v_avg, 0);
END //

DELIMITER ;

SELECT get_avg_work_cost() AS средняя_стоимость;

--Функция 3. Общая сумма затрат по заявке

DELIMITER //

CREATE FUNCTION get_request_total_cost(p_request_id INT)
RETURNS DECIMAL(10,2)
DETERMINISTIC
BEGIN
  DECLARE v_total DECIMAL(10,2);

  SELECT SUM(work_cost) INTO v_total
  FROM work_executions
  WHERE request_id = p_request_id;

  RETURN IFNULL(v_total, 0);
END //

DELIMITER ;

SELECT get_request_total_cost(400001) AS сумма_по_заявке;

-- Проверка всего вместе 
-- статистика
CALL calc_work_statistics();

-- функции
SELECT count_works_by_status(1);
SELECT get_avg_work_cost();
SELECT get_request_total_cost(400001);

-- посмотреть, что записалось в таблицу статистики
SELECT * FROM work_statistics;



-- создание триггеров (TRIGGER)

-- Таблица-счётчик количества работ (аналог «товаров/услуг»)
CREATE TABLE IF NOT EXISTS work_counts (
  counter_name  VARCHAR(50) PRIMARY KEY,
  counter_value INT NOT NULL DEFAULT 0
);

-- Заполняем текущим количеством
INSERT INTO work_counts (counter_name, counter_value)
SELECT 'total_works', COUNT(*) FROM work_executions
ON DUPLICATE KEY UPDATE counter_value = VALUES(counter_value);


-- Триггер 1: увеличение счётчика при добавлении работы
DELIMITER //
CREATE TRIGGER trg_work_count_insert
AFTER INSERT ON work_executions
FOR EACH ROW
BEGIN
  UPDATE work_counts
  SET counter_value = counter_value + 1
  WHERE counter_name = 'total_works';
END//
DELIMITER ;


-- Триггер 2: уменьшение счётчика при удалении работы
DELIMITER //
CREATE TRIGGER trg_work_count_delete
AFTER DELETE ON work_executions --срабатывает после вставки строки в work_executions
FOR EACH ROW
BEGIN
  UPDATE work_counts
  SET counter_value = counter_value - 1
  WHERE counter_name = 'total_works';
END//
DELIMITER ;


-- Проверка

SELECT * FROM work_counts;

-- Добавляем новую работу (триггер должен увеличить счётчик)
INSERT INTO work_executions (request_id, equipment_id, actual_completion_date, work_description, work_cost, status_id)
VALUES (400004, 500001, '2025-02-16', 'Проверка триггера', 1500.00, 1);

-- Проверяем, что счётчик увеличился
SELECT * FROM work_counts;

-- Удаляем тестовую запись
DELETE FROM work_executions
WHERE request_id = 400004 AND equipment_id = 500001;

-- Счётчик должен уменьшиться
SELECT * FROM work_counts;




-- создание курсоров (DECLARE … CURSOR)

--Таблица для резервной копии
CREATE TABLE IF NOT EXISTS work_executions_backup LIKE work_executions;

-- Курсор 1. Резервное копирование таблицы work_executions 
DELIMITER //
CREATE PROCEDURE backup_works()
BEGIN
  DECLARE v_req INT;
  DECLARE v_eq INT;
  DECLARE v_date DATE;
  DECLARE v_desc TEXT;
  DECLARE v_cost DECIMAL(10,2);
  DECLARE v_stat INT;
  DECLARE done INT DEFAULT 0;

  DECLARE cur CURSOR FOR 
    SELECT request_id, equipment_id, actual_completion_date, 
           work_description, work_cost, status_id 
    FROM work_executions;

  DECLARE CONTINUE HANDLER FOR NOT FOUND SET done = 1;

  OPEN cur;

  read_loop: LOOP --бесконечный цикл
    FETCH cur INTO v_req, v_eq, v_date, v_desc, v_cost, v_stat;
    IF done = 1 THEN
      LEAVE read_loop;
    END IF;

    INSERT INTO work_executions_backup 
    VALUES (v_req, v_eq, v_date, v_desc, v_cost, v_stat);
  END LOOP;

  CLOSE cur;
END//
DELIMITER ;


--Курсор 2. Вывод работ дороже указанной суммы
DELIMITER //
CREATE PROCEDURE show_works_over(p_min DECIMAL(10,2))
BEGIN
  DECLARE v_req INT;
  DECLARE v_eq INT;
  DECLARE v_cost DECIMAL(10,2);
  DECLARE done INT DEFAULT 0;

  DECLARE cur CURSOR FOR 
    SELECT request_id, equipment_id, work_cost 
    FROM work_executions 
    WHERE work_cost > p_min;

  DECLARE CONTINUE HANDLER FOR NOT FOUND SET done = 1;

  OPEN cur;

  read_loop: LOOP
    FETCH cur INTO v_req, v_eq, v_cost;
    IF done = 1 THEN
      LEAVE read_loop;
    END IF;

    SELECT v_req AS request_id, v_eq AS equipment_id, v_cost AS cost;
  END LOOP;

  CLOSE cur;
END//
DELIMITER ;


-- Курсор 3. Подсчёт общей стоимости по заявкам 
DELIMITER //
CREATE PROCEDURE sum_by_request()
BEGIN
  DECLARE v_req INT;
  DECLARE v_sum DECIMAL(12,2);
  DECLARE done INT DEFAULT 0;

  DECLARE cur CURSOR FOR 
    SELECT request_id, SUM(work_cost) 
    FROM work_executions 
    GROUP BY request_id;

  DECLARE CONTINUE HANDLER FOR NOT FOUND SET done = 1;

  OPEN cur;

  read_loop: LOOP
    FETCH cur INTO v_req, v_sum;
    IF done = 1 THEN
      LEAVE read_loop;
    END IF;

    SELECT v_req AS request_id, v_sum AS total_cost;
  END LOOP;

  CLOSE cur;
END//
DELIMITER ;

-- очищаем бэкап перед повторным запуском
TRUNCATE TABLE work_executions_backup;

CALL backup_works();
SELECT * FROM work_executions_backup;

CALL show_works_over(5000);

CALL sum_by_request();

-- 4 ЧАСТЬ
-- 1.1. Количество пропусков (NULL и пустые строки) по каждому столбцу
SELECT
    SUM(CASE WHEN id IS NULL OR id = '' THEN 1 ELSE 0 END) AS id_null,
    SUM(CASE WHEN request_num IS NULL OR request_num = '' THEN 1 ELSE 0 END) AS request_num_null,
    SUM(CASE WHEN completion_date IS NULL OR completion_date = '' THEN 1 ELSE 0 END) AS date_null,
    SUM(CASE WHEN building IS NULL OR building = '' THEN 1 ELSE 0 END) AS building_null,
    SUM(CASE WHEN equipment IS NULL OR equipment = '' THEN 1 ELSE 0 END) AS equipment_null,
    SUM(CASE WHEN executor IS NULL OR executor = '' THEN 1 ELSE 0 END) AS executor_null,
    SUM(CASE WHEN department IS NULL OR department = '' THEN 1 ELSE 0 END) AS department_null,
    SUM(CASE WHEN category IS NULL OR category = '' THEN 1 ELSE 0 END) AS category_null,
    SUM(CASE WHEN priority IS NULL OR priority = '' THEN 1 ELSE 0 END) AS priority_null,
    SUM(CASE WHEN status1 IS NULL OR status1 = '' THEN 1 ELSE 0 END) AS status_null,
    SUM(CASE WHEN cost IS NULL OR cost = '' THEN 1 ELSE 0 END) AS cost_null,
    SUM(CASE WHEN duration IS NULL OR duration = '' THEN 1 ELSE 0 END) AS duration_null,
    SUM(CASE WHEN materials IS NULL OR materials = '' THEN 1 ELSE 0 END) AS materials_null
FROM raw_building_maintenance;

-- 1.2. Пример использования COALESCE для подстановки значения при пропуске
SELECT
    id,
    COALESCE(cost, '0') AS cost_filled,
    COALESCE(materials, '0') AS materials_filled
FROM raw_building_maintenance
WHERE cost IS NULL OR cost = '' OR materials IS NULL OR materials = '';

-- 1.3. Поиск полных дубликатов строк (по всем столбцам)
SELECT id, request_num, completion_date, building, equipment, executor,
       department, category, priority, status1, cost, duration, materials,
       COUNT(*) AS cnt
FROM raw_building_maintenance
GROUP BY id, request_num, completion_date, building, equipment, executor,
         department, category, priority, status1, cost, duration, materials
HAVING COUNT(*) > 1;

-- 1.4. Поиск дубликатов по номеру заявки (request_num)
SELECT request_num, COUNT(*) AS cnt
FROM raw_building_maintenance
GROUP BY request_num
HAVING COUNT(*) > 1;

-- 1.5 Очищение 
delete from raw_building_maintenance
where cost_num < 0
   or duration_num < 0
   or materials_int < 0
   or cost is null or trim(cost) = ''
   or duration is null or trim(duration) = ''
   or materials is null or trim(materials) = ''
   or status1 is null or trim(status1) = '';

-- 2.1. Приводим статусы к нижнему регистру и убираем лишние точки/пробелы
UPDATE raw_building_maintenance
SET status1 = LOWER(TRIM(TRAILING '.' FROM TRIM(status1)));

-- 2.2. Приводим к единому виду (например, «с замечаниями» → «выполнена с замечаниями»)
UPDATE raw_building_maintenance
SET status1 = 'выполнена с замечаниями'
WHERE status1 IN ('с замечаниями', 'выполнена с замечаниями');

UPDATE raw_building_maintenance
SET status1 = 'выполнена'
WHERE status1 = 'выполнена';

-- 2.3. Унификация категории и приоритета (первая буква заглавная)
UPDATE raw_building_maintenance
SET category = CONCAT(UPPER(LEFT(category, 1)), LOWER(SUBSTRING(category, 2)));-- делает первую букву заглавной , а все остальыми прописыми 

UPDATE raw_building_maintenance
SET priority = CONCAT(UPPER(LEFT(priority, 1)), LOWER(SUBSTRING(priority, 2)));

-- Проверка результата
SELECT DISTINCT status1 FROM raw_building_maintenance;
SELECT DISTINCT category FROM raw_building_maintenance;
SELECT DISTINCT priority FROM raw_building_maintenance;

-- 3.1. Просмотр преобразованных значений (без изменения таблицы)
SELECT
    id,
    STR_TO_DATE(completion_date, '%d.%m.%Y') AS completion_date_date,
    CAST(REPLACE(cost, ',', '.') AS DECIMAL(12,2)) AS cost_num,
    CAST(REPLACE(duration, ',', '.') AS DECIMAL(8,2)) AS duration_num,
    CAST(NULLIF(materials, '') AS UNSIGNED) AS materials_int
FROM raw_building_maintenance;

-- 3.2. Добавляем новые столбцы с правильными типами
ALTER TABLE raw_building_maintenance
    ADD COLUMN completion_date_date DATE,
    ADD COLUMN cost_num DECIMAL(12,2),
    ADD COLUMN duration_num DECIMAL(8,2),
    ADD COLUMN materials_int INT;

-- 3.3. Заполняем новые столбцы преобразованными значениями
UPDATE raw_building_maintenance
SET
    completion_date_date = STR_TO_DATE(completion_date, '%d.%m.%Y'),
    cost_num = CAST(REPLACE(cost, ',', '.') AS DECIMAL(12,2)),
    duration_num = CAST(REPLACE(duration, ',', '.') AS DECIMAL(8,2)),
    materials_int = CAST(NULLIF(materials, '') AS UNSIGNED);

-- Проверка
SELECT id, completion_date, completion_date_date, cost, cost_num, duration, duration_num, materials, materials_int
FROM raw_building_maintenance
LIMIT 10;

-- 4.1. Вычисляем Q1, Q3 и IQR для cost_num
WITH quartiles AS (
    SELECT
        MAX(CASE WHEN quart = 1 THEN cost_num END) AS q1,
        MAX(CASE WHEN quart = 3 THEN cost_num END) AS q3
    FROM (
        SELECT cost_num, NTILE(4) OVER (ORDER BY cost_num) AS quart
        FROM raw_building_maintenance
        WHERE cost_num IS NOT NULL
    ) AS t
),
bounds AS (
    SELECT q1, q3, (q3 - q1) AS iqr,
           q1 - 1.5 * (q3 - q1) AS lower_bound,
           q3 + 1.5 * (q3 - q1) AS upper_bound
    FROM quartiles
)
SELECT r.id, r.cost_num, b.lower_bound, b.upper_bound
FROM raw_building_maintenance r
CROSS JOIN bounds b
WHERE r.cost_num IS NOT NULL
  AND (r.cost_num < b.lower_bound OR r.cost_num > b.upper_bound);

-- 4.2. Простой метод: выбросы по правилу «среднее ± 2 стандартных отклонения»
WITH stats AS (
    SELECT AVG(cost_num) AS mean_cost, STDDEV(cost_num) AS std_cost
    FROM raw_building_maintenance
    WHERE cost_num IS NOT NULL
)
SELECT r.id, r.cost_num, s.mean_cost, s.std_cost
FROM raw_building_maintenance r
CROSS JOIN stats s-- присоединяет одну строку stats ко всем строкам таблицы.
WHERE r.cost_num IS NOT NULL
  AND ABS(r.cost_num - s.mean_cost) > 2 * s.std_cost;

-- 5.1. среднее, ст. отклонение, минимум, максимум, количество
select count(cost_num) as n,
       avg(cost_num) as avg_cost,
       stddev(cost_num) as std_cost,
       min(cost_num) as min_cost,
       max(cost_num) as max_cost
from raw_building_maintenance
where cost_num is not null;

-- 5.2. мода для status1 (самое частое значение)
select status1, count(*) as freq
from raw_building_maintenance
where status1 is not null and status1 <> ''
group by status1
order by freq desc
limit 1;

-- 5.3. мода для materials_int
select materials_int, count(*) as freq
from raw_building_maintenance
where materials_int is not null
group by materials_int
order by freq desc
limit 1;

-- 5.4. квартили через ntile
select quart,
       min(cost_num) as min_val,
       max(cost_num) as max_val,
       avg(cost_num) as avg_val
from (
    select cost_num, ntile(4) over (order by cost_num) as quart
    from raw_building_maintenance
    where cost_num is not null
) t
group by quart
order by quart;

-- 5.5. медиана через row_number
select avg(cost_num) as median_cost
from (
    select cost_num,
           row_number() over (order by cost_num) as rn, --ROW_NUMBER() OVER (ORDER BY cost_num) — номер строки в отсортированном по возрастанию списке.
           count(*) over () as cnt --COUNT(*) OVER () — общее количество строк (окно без PARTITION/ORDER = все строки)
    from raw_building_maintenance
    where cost_num is not null
) t
where rn in (floor((cnt+1)/2), ceil((cnt+1)/2));

-- 5.6. статистика по категориям
select category,
       count(*) as n,
       avg(cost_num) as avg_cost,
       stddev(cost_num) as std_cost,
       min(cost_num) as min_cost,
       max(cost_num) as max_cost
from raw_building_maintenance
where cost_num is not null
group by category;

-- 6.1. ранг по стоимости
select id, building, cost_num,
       dense_rank() over (order by cost_num desc) as rank_by_cost --DENSE_RANK() OVER (ORDER BY cost_num DESC) — присваивает ранг по убыванию стоимости
from raw_building_maintenance
where cost_num is not null
order by rank_by_cost;

-- 6.2. ранг внутри категории
select id, category, cost_num,
       dense_rank() over (partition by category order by cost_num desc) as rank_in_category
from raw_building_maintenance
where cost_num is not null;

-- 6.3. сравнение row_number, rank, dense_rank
select id, cost_num,
       row_number() over (order by cost_num desc) as row_num,
       rank() over (order by cost_num desc) as rank_,
       dense_rank() over (order by cost_num desc) as dense_rank_
from raw_building_maintenance
where cost_num is not null
limit 20;

-- 7.1. на 4 группы по стоимости
select id, building, cost_num,
       ntile(4) over (order by cost_num) as cost_quartile
from raw_building_maintenance
where cost_num is not null
order by cost_num;

-- 7.2. на 10 групп (децили)
select decile,
       count(*) as cnt,
       min(cost_num) as min_cost,
       max(cost_num) as max_cost,
       avg(cost_num) as avg_cost
from (
    select cost_num, ntile(10) over (order by cost_num) as decile
    from raw_building_maintenance
    where cost_num is not null
) t
group by decile
order by decile;

-- 7.3. на 3 группы внутри каждой категории
select id, category, cost_num,
       ntile(3) over (partition by category order by cost_num) as tertile
from raw_building_maintenance
where cost_num is not null;

-- 8. Смещение (lag)

-- 8.1. стоимость предыдущей заявки по дате
select id, completion_date_date, cost_num,
       lag(cost_num) over (order by completion_date_date) as prev_cost,
       cost_num - lag(cost_num) over (order by completion_date_date) as diff_prev
from raw_building_maintenance
where cost_num is not null
order by completion_date_date;

-- 8.2. lag на 2 позиции назад, вместо NULL подставляем 0
select id, completion_date_date, cost_num,
       ifnull(lag(cost_num, 2) over (order by completion_date_date), 0) as cost_2_back
from raw_building_maintenance
where cost_num is not null
order by completion_date_date;

-- 8.3. lag внутри каждого здания
select building, id, completion_date_date, cost_num,
       lag(cost_num) over (partition by building order by completion_date_date) as prev_cost_building
from raw_building_maintenance
where cost_num is not null
order by building, completion_date_date;

-- 8.4. lead (следующая заявка)
select id, completion_date_date, cost_num,
       lead(cost_num) over (order by completion_date_date) as next_cost
from raw_building_maintenance
where cost_num is not null
order by completion_date_date;

-- 9. Фреймы (rows) и скользящее среднее

-- 9.1. скользящее среднее по 3 строкам (текущая + 2 предыдущие)
select id, completion_date_date, cost_num,
       avg(cost_num) over (order by completion_date_date rows between 2 preceding and current row) as moving_avg_3
from raw_building_maintenance
where cost_num is not null
order by completion_date_date;

-- 9.2. скользящее среднее по 5 строкам (2 до и 2 после)
select id, completion_date_date, cost_num,
       avg(cost_num) over (order by completion_date_date rows between 2 preceding and 2 following) as moving_avg_5
from raw_building_maintenance
where cost_num is not null
order by completion_date_date;

-- 9.3. скользящие сумма, минимум, максимум
select id, completion_date_date, cost_num,
       sum(cost_num) over (order by completion_date_date rows between 2 preceding and current row) as running_sum_3,
       min(cost_num) over (order by completion_date_date rows between 2 preceding and current row) as running_min_3,
       max(cost_num) over (order by completion_date_date rows between 2 preceding and current row) as running_max_3
from raw_building_maintenance
where cost_num is not null
order by completion_date_date;

-- 9.4. скользящее среднее внутри каждого здания
select building, id, completion_date_date, cost_num,
       avg(cost_num) over (partition by building order by completion_date_date rows between 1 preceding and current row) as moving_avg_2
from raw_building_maintenance
where cost_num is not null
order by building, completion_date_date;

-- 9.5. накопительное среднее и сумма
select id, completion_date_date, cost_num,
       avg(cost_num) over (order by completion_date_date rows between unbounded preceding and current row) as cumulative_avg,
       sum(cost_num) over (order by completion_date_date rows between unbounded preceding and current row) as cumulative_sum
from raw_building_maintenance
where cost_num is not null
order by completion_date_date;
