
-- создание базы данных (CREATE DATABASE)

/* получение списка БД на сервере */
SHOW DATABASES;

/* расположение БД */
SELECT @@datadir;

/* создание базы данных */
CREATE DATABASE building_maintenance;

/* сделать БД активной */
USE building_maintenance;

/* получение списка таблиц текущей БД на сервере */
SHOW TABLES;


-- создание таблиц и связей (CREATE TABLE)


/* Создание справочников */
CREATE TABLE departments (
  department_id INT PRIMARY KEY AUTO_INCREMENT,
  department_name VARCHAR(255) NOT NULL
);

CREATE TABLE building_types (
  building_type_id INT PRIMARY KEY AUTO_INCREMENT,
  building_type_name VARCHAR(255) NOT NULL
);

CREATE TABLE systems (
  system_id INT PRIMARY KEY AUTO_INCREMENT,
  system_name VARCHAR(255) NOT NULL
);

CREATE TABLE request_sources (
  source_id INT PRIMARY KEY AUTO_INCREMENT,
  source_name VARCHAR(255) NOT NULL
);

CREATE TABLE request_categories (
  category_id INT PRIMARY KEY AUTO_INCREMENT,
  category_name VARCHAR(255) NOT NULL
);

CREATE TABLE priorities (
  priority_id INT PRIMARY KEY AUTO_INCREMENT,
  priority_name VARCHAR(255) NOT NULL
);

CREATE TABLE criticality_levels (
  criticality_level_id INT PRIMARY KEY AUTO_INCREMENT,
  criticality_level_name VARCHAR(255) NOT NULL
);

CREATE TABLE work_statuses (
  status_id INT PRIMARY KEY AUTO_INCREMENT,
  status_name VARCHAR(255) NOT NULL
);

CREATE TABLE accident_types (
  accident_type_id INT PRIMARY KEY AUTO_INCREMENT,
  accident_type_name VARCHAR(255) NOT NULL,
  criticality_level_id INT,
  FOREIGN KEY (criticality_level_id) REFERENCES criticality_levels (criticality_level_id)
);

/* Создание основных сущностей */
CREATE TABLE requesters (
  requester_id INT PRIMARY KEY AUTO_INCREMENT,
  requester_full_name VARCHAR(255) NOT NULL,
  requester_phone VARCHAR(50) NOT NULL,
  requester_premises VARCHAR(100)
);

CREATE TABLE executors (
  executor_id INT PRIMARY KEY AUTO_INCREMENT,
  executor_full_name VARCHAR(255) NOT NULL,
  department_id INT,
  FOREIGN KEY (department_id) REFERENCES departments (department_id)
);

CREATE TABLE buildings (
  building_id INT PRIMARY KEY AUTO_INCREMENT,
  building_name VARCHAR(255) NOT NULL,
  building_type_id INT,
  building_address VARCHAR(255) NOT NULL,
  FOREIGN KEY (building_type_id) REFERENCES building_types (building_type_id)
);

CREATE TABLE equipment (
  equipment_id INT PRIMARY KEY AUTO_INCREMENT,
  equipment_name VARCHAR(255) NOT NULL,
  model VARCHAR(255),
  equipment_location VARCHAR(255) NOT NULL,
  building_id INT,
  FOREIGN KEY (building_id) REFERENCES buildings (building_id)
);

/* Реализация связи М:М через составной первичный ключ */
CREATE TABLE equipment_systems (
  equipment_id INT,
  system_id INT,
  PRIMARY KEY (equipment_id, system_id),
  FOREIGN KEY (equipment_id) REFERENCES equipment (equipment_id),
  FOREIGN KEY (system_id) REFERENCES systems (system_id)
);

/* Основные события */
CREATE TABLE requests (
  request_id INT PRIMARY KEY AUTO_INCREMENT,
  receipt_date DATE NOT NULL,
  source_id INT,
  requester_id INT,
  category_id INT,
  priority_id INT,
  accident_type_id INT,
  building_id INT,
  problem_location VARCHAR(255) NOT NULL,
  desired_due_date DATE,
  executor_id INT,
  assigned_at DATETIME NOT NULL,
  planned_due_date DATE NOT NULL,
  FOREIGN KEY (source_id) REFERENCES request_sources (source_id),
  FOREIGN KEY (requester_id) REFERENCES requesters (requester_id),
  FOREIGN KEY (category_id) REFERENCES request_categories (category_id),
  FOREIGN KEY (priority_id) REFERENCES priorities (priority_id),
  FOREIGN KEY (accident_type_id) REFERENCES accident_types (accident_type_id),
  FOREIGN KEY (building_id) REFERENCES buildings (building_id),
  FOREIGN KEY (executor_id) REFERENCES executors (executor_id)
);

CREATE TABLE work_executions (
  request_id INT,
  equipment_id INT,
  actual_completion_date DATE,
  work_description TEXT,
  work_cost DECIMAL(10, 2) NOT NULL DEFAULT 0,
  status_id INT,
  PRIMARY KEY (request_id, equipment_id),
  FOREIGN KEY (request_id) REFERENCES requests (request_id),
  FOREIGN KEY (equipment_id) REFERENCES equipment (equipment_id),
  FOREIGN KEY (status_id) REFERENCES work_statuses (status_id)
);


-- изменение структуры таблиц (ALTER TABLE)


/* 1. Пример изменения типа поля (ALTER TABLE) */
ALTER TABLE requesters MODIFY requester_premises VARCHAR(200);

/* 2. Пример добавления нового столбца (ALTER TABLE) */
ALTER TABLE requests ADD COLUMN additional_notes TEXT;

/* 3. Реализация бизнес-правила "Стоимость работ не может быть < 0"
   с помощью ТРИГГЕРА */
DELIMITER //
CREATE TRIGGER trg_work_cost_non_negative
BEFORE INSERT ON work_executions
FOR EACH ROW
BEGIN
  IF NEW.work_cost < 0 THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Стоимость работ не может быть отрицательной';
  END IF;
END//
DELIMITER ;

DELIMITER //
CREATE TRIGGER trg_work_cost_non_negative_upd
BEFORE UPDATE ON work_executions
FOR EACH ROW
BEGIN
  IF NEW.work_cost < 0 THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Стоимость работ не может быть отрицательной';
  END IF;
END//
DELIMITER ;


-- вставка записей (INSERT INTO)


/* Вставка справочников (явно указываем ID из Excel) */
INSERT INTO departments (department_id, department_name) VALUES
(1, 'Служба эксплуатации'),
(2, 'Лифтовая служба'),
(3, 'Подрядчик: отопление'),
(4, 'Электротехническая служба');

INSERT INTO building_types (building_type_id, building_type_name) VALUES
(1, 'Многоквартирный дом'),
(2, 'Бизнес-центр'),
(3, 'Торговый центр'),
(4, 'Образовательное учреждение');

INSERT INTO systems (system_id, system_name) VALUES
(1, 'Электроснабжение'),
(2, 'Лифты'),
(3, 'Отопление'),
(4, 'Водоснабжение');

INSERT INTO request_sources (source_id, source_name) VALUES
(1, 'Телефон'),
(2, 'Мобильное приложение'),
(3, 'Веб-форма'),
(4, 'Обход'),
(5, 'Датчик');

INSERT INTO request_categories (category_id, category_name) VALUES
(1, 'Аварийная'),
(2, 'Плановая');

INSERT INTO priorities (priority_id, priority_name) VALUES
(1, 'Срочная'),
(2, 'Плановая'),
(3, 'Аварийная');

INSERT INTO criticality_levels (criticality_level_id, criticality_level_name) VALUES
(1, 'Высокий'),
(2, 'Критический');

INSERT INTO accident_types (accident_type_id, accident_type_name, criticality_level_id) VALUES
(1, 'Протечка кровли', 1),
(2, 'Остановка лифта', 2),
(3, 'Утечка теплоносителя', 1);

INSERT INTO work_statuses (status_id, status_name) VALUES
(1, 'Выполнена'),
(2, 'Выполнена с замечаниями');

/* Вставка основных сущностей */
INSERT INTO requesters (requester_id, requester_full_name, requester_phone, requester_premises) VALUES
(100001, 'Иванов Иван Иванович', ' +7 (912) 345-67-89', 'кв. 45'),
(100002, 'Петрова Анна Сергеевна', ' +7 (903) 111-22-33', 'офис 210'),
(100003, 'Сидоров Пётр Алексеевич', ' +7 (925) 777-88-99', 'кв. 12'),
(100004, 'Кузнецова Мария Олеговна', ' +7 (916) 555-44-33', 'кв. 87'),
(100005, 'ООО «Ромашка» (Смирнов А.В.)', ' +7 (495) 123-45-67', 'офис 305');

INSERT INTO executors (executor_id, executor_full_name, department_id) VALUES
(200001, 'Николаев Дмитрий Петрович', 1),
(200002, 'Фёдоров Алексей Игоревич', 2),
(200003, 'Волкова Елена Андреевна', 1),
(200004, 'ООО «ТеплоСервис» (Морозов К.Л.)', 3),
(200005, 'Захаров Игорь Валерьевич', 4);

INSERT INTO buildings (building_id, building_name, building_type_id, building_address) VALUES
(300001, 'ЖК «Северный», корпус 3', 1, 'г. Москва, ул. Полярная, д. 15, к. 3'),
(300002, 'БЦ «Гранит»', 2, 'г. Москва, ул. Ленина, д. 42'),
(300003, 'ЖК «Южный парк», корпус 1', 1, 'г. Москва, ул. Садовая, д. 8, к. 1'),
(300004, 'ТЦ «Меркурий»', 3, 'г. Москва, пр. Мира, д. 100'),
(300005, 'Школа № 125', 4, 'г. Москва, ул. Школьная, д. 5');

INSERT INTO equipment (equipment_id, equipment_name, model, equipment_location, building_id) VALUES
(500001, 'Лифт пассажирский', 'OTIS Gen2', 'Подъезд 1, лифтовая шахта', 300001),
(500002, 'Насос циркуляционный', 'Grundfos MAGNA3', 'Подвал, тепловой пункт', 300002),
(500003, 'Лифт пассажирский', 'KONE MonoSpace', 'Подъезд 2, лифтовая шахта', 300003),
(500004, 'Щит распределительный', 'IEK ARMAT', '3 этаж, электрощитовая', 300004),
(500005, 'Котёл водогрейный', 'Bosch GB162', 'Подвал, котельная', 300005),
(500006, 'Насос повысительный', 'Wilо Helix', 'Подвал, водомерный узел', 300001);

INSERT INTO equipment_systems (equipment_id, system_id) VALUES
(500001, 1),
(500001, 2),
(500002, 3),
(500003, 2),
(500004, 1),
(500005, 3),
(500006, 4);

/* Вставка заявок и выполнения работ */
INSERT INTO requests (request_id, receipt_date, source_id, requester_id, category_id, priority_id, accident_type_id, building_id, problem_location, desired_due_date, executor_id, assigned_at, planned_due_date) VALUES
(400001, '2025-02-10', 1, 100001, 1, 1, 1, 300001, 'ЖК Северный, подъезд 2, этаж 5', '2025-02-11', 200001, '2025-02-10 09:15:00', '2025-02-11'),
(400002, '2025-02-11', 2, 100002, 2, 2, NULL, 300002, 'БЦ Гранит, офис 210', '2025-02-15', 200003, '2025-02-11 10:00:00', '2025-02-14'),
(400003, '2025-02-12', 3, 100003, 1, 3, 2, 300003, 'ЖК Южный парк, подъезд 1', '2025-02-12', 200002, '2025-02-12 08:30:00', '2025-02-12'),
(400004, '2025-02-13', 4, 100004, 2, 2, NULL, 300004, 'ТЦ Меркурий, 3 этаж', '2025-02-20', 200005, '2025-02-13 14:20:00', '2025-02-19'),
(400005, '2025-02-14', 5, 100005, 1, 1, 3, 300005, 'Школа № 125, подвал', '2025-02-14', 200004, '2025-02-14 07:05:00', '2025-02-14');

INSERT INTO work_executions (request_id, equipment_id, actual_completion_date, work_description, work_cost, status_id) VALUES
(400001, 500006, '2025-02-11', 'Заменён участок трубопровода, устранена протечка', 12500.00, 1),
(400002, 500002, '2025-02-14', 'Проведено ТО, заменён фильтр', 3200.00, 1),
(400003, 500003, '2025-02-12', 'Восстановлена работа лифта, заменён датчик двери', 8900.00, 1),
(400004, 500004, '2025-02-19', 'Замена автоматического выключателя', 1800.00, 2),
(400005, 500005, '2025-02-14', 'Устранена утечка, заменена прокладка фланца', 5400.00, 1),
(400001, 500001, '2025-02-11', 'Диагностика лифтового оборудования после протечки', 2000.00, 1);


-- обновление записей (UPDATE)


/* Обновление статуса работы */
UPDATE work_executions
SET status_id = 2
WHERE request_id = 400002 AND equipment_id = 500002;

/* Обновление стоимости работ */
UPDATE work_executions
SET work_cost = 11500.00
WHERE request_id = 400001 AND equipment_id = 500006;

-- удаление записей (DELETE FROM)


/* Удаление ошибочно внесенной записи */
DELETE FROM work_executions
WHERE request_id = 400004 AND equipment_id = 500004;


-- создание пользователей (CREATE USER) и наделение их правами (GRANT)


/* Создание диспетчера (чтение всего, изменение только заявок) */
CREATE USER 'dispatcher'@'localhost' IDENTIFIED BY 'DispatcherPass123!';
GRANT SELECT ON building_maintenance.* TO 'dispatcher'@'localhost';
GRANT INSERT, UPDATE ON building_maintenance.requests TO 'dispatcher'@'localhost';

/* Создание администратора (полные права) */
CREATE USER 'sys_admin'@'localhost' IDENTIFIED BY 'AdminPass456!';
GRANT ALL PRIVILEGES ON building_maintenance.* TO 'sys_admin'@'localhost';

/* Применение изменений */
FLUSH PRIVILEGES;

-- выгрузка метаданных всех получившихся таблиц (DESCRIBE)


DESCRIBE departments;
SHOW COLUMNS FROM departments;
DESCRIBE building_types;
SHOW COLUMNS FROM building_types;
DESCRIBE systems;
SHOW COLUMNS FROM systems;
DESCRIBE request_sources;
SHOW COLUMNS FROM request_sources;
DESCRIBE request_categories;
SHOW COLUMNS FROM request_categories;
DESCRIBE priorities;
SHOW COLUMNS FROM priorities;
DESCRIBE criticality_levels;
SHOW COLUMNS FROM criticality_levels;
DESCRIBE accident_types;
SHOW COLUMNS FROM accident_types;
DESCRIBE work_statuses;
SHOW COLUMNS FROM work_statuses;
DESCRIBE requesters;
SHOW COLUMNS FROM requesters;
DESCRIBE executors;
SHOW COLUMNS FROM executors;
DESCRIBE buildings;
SHOW COLUMNS FROM buildings;
DESCRIBE equipment;
SHOW COLUMNS FROM equipment;
DESCRIBE equipment_systems;
SHOW COLUMNS FROM equipment_systems;
DESCRIBE requests;
SHOW COLUMNS FROM requests;
DESCRIBE work_executions;
SHOW COLUMNS FROM work_executions;

-- ЧАСТЬ 2. ЗАПРОСЫ

-- неявное соединение таблиц с фильтром (WHERE) и сортировкой (ORDER BY)


/* Запрос 1.1: Список аварийных заявок с контактами заявителей */
SELECT
    r.request_id AS Номер_заявки,
    r.receipt_date AS Дата_поступления,
    req.requester_full_name AS Заявитель,
    b.building_name AS Здание,
    c.category_name AS Категория,
    p.priority_name AS Приоритет,
    exec.executor_full_name AS Исполнитель,
    r.problem_location AS Место_проблемы
FROM requests r, requesters req, buildings b, request_categories c, priorities p, executors exec
WHERE r.requester_id = req.requester_id
  AND r.building_id = b.building_id
  AND r.category_id = c.category_id
  AND r.priority_id = p.priority_id
  AND r.executor_id = exec.executor_id
  AND c.category_name = 'Аварийная'
ORDER BY r.receipt_date DESC;

/* Запрос 1.2: Оборудование в бизнес-центрах */
SELECT
    e.equipment_name AS Оборудование,
    e.model AS Модель,
    e.equipment_location AS Расположение,
    b.building_name AS Здание
FROM equipment e, buildings b, building_types bt
WHERE e.building_id = b.building_id
  AND b.building_type_id = bt.building_type_id
  AND bt.building_type_name = 'Бизнес-центр'
ORDER BY b.building_name, e.equipment_location;

/* Запрос 1.3: Заявки из мобильного приложения */
SELECT
    r.request_id AS Номер_заявки,
    src.source_name AS Источник,
    exec.executor_full_name AS Исполнитель,
    d.department_name AS Подразделение,
    r.planned_due_date AS Планируемая_дата
FROM requests r, request_sources src, executors exec, departments d
WHERE r.source_id = src.source_id
  AND r.executor_id = exec.executor_id
  AND exec.department_id = d.department_id
  AND src.source_name = 'Мобильное приложение'
ORDER BY d.department_name;


-- явное соединение таблиц (JOIN)


/* Запрос 2.1: Отчет по выполненным работам (INNER JOIN) */
SELECT
    we.request_id AS Номер_заявки,
    e.equipment_name AS Оборудование,
    e.model AS Модель,
    we.actual_completion_date AS Дата_выполнения,
    we.work_cost AS Стоимость,
    ws.status_name AS Статус_работы,
    exec.executor_full_name AS Исполнитель,
    d.department_name AS Подразделение
FROM work_executions we
JOIN requests r ON we.request_id = r.request_id
JOIN equipment e ON we.equipment_id = e.equipment_id
JOIN work_statuses ws ON we.status_id = ws.status_id
JOIN executors exec ON r.executor_id = exec.executor_id
JOIN departments d ON exec.department_id = d.department_id
ORDER BY we.work_cost DESC;

/* Запрос 2.2: Сравнение плановых и фактических дат (LEFT JOIN) */
SELECT
    r.request_id AS Заявка,
    r.planned_due_date AS Плановая_дата,
    we.actual_completion_date AS Фактическая_дата,
    p.priority_name AS Приоритет
FROM requests r
LEFT JOIN work_executions we ON r.request_id = we.request_id
JOIN priorities p ON r.priority_id = p.priority_id
ORDER BY r.planned_due_date;

-- агрегирующие операции (SUM, AVG, COUNT, MAX, MIN)


/* Запрос 3.1: Общая финансовая статистика по ремонтам */
SELECT
    COUNT(*) AS Всего_работ,
    SUM(work_cost) AS Общая_сумма,
    AVG(work_cost) AS Средняя_стоимость,
    MAX(work_cost) AS Максимальная_стоимость,
    MIN(work_cost) AS Минимальная_стоимость
FROM work_executions;

/* Запрос 3.2: Статистика поступивших заявок */
SELECT
    COUNT(request_id) AS Всего_заявок,
    COUNT(DISTINCT requester_id) AS Уникальных_заявителей,
    COUNT(DISTINCT building_id) AS Задействовано_зданий
FROM requests;

/* Запрос 3.3: Средняя стоимость ремонта по типам зданий */
SELECT
    bt.building_type_name AS Тип_здания,
    AVG(we.work_cost) AS Средняя_стоимость_ремонта,
    MAX(we.work_cost) AS Самый_дорогой_ремонт
FROM work_executions we
JOIN requests r ON we.request_id = r.request_id
JOIN buildings b ON r.building_id = b.building_id
JOIN building_types bt ON b.building_type_id = bt.building_type_id
GROUP BY bt.building_type_name;


-- группировка GROUP BY и фильтрация HAVING


/* Запрос 4.1: Здания с высокими затратами на ремонт */
SELECT
    b.building_name AS Здание,
    COUNT(we.request_id) AS Количество_работ,
    SUM(we.work_cost) AS Суммарные_затраты
FROM work_executions we
JOIN requests r ON we.request_id = r.request_id
JOIN buildings b ON r.building_id = b.building_id
GROUP BY b.building_id, b.building_name
HAVING SUM(we.work_cost) > 5000
ORDER BY Суммарные_затраты DESC;

/* Запрос 4.2: Анализ аварий по уровням критичности */
SELECT
    cl.criticality_level_name AS Уровень_критичности,
    acc.accident_type_name AS Тип_аварии,
    COUNT(r.request_id) AS Количество_случаев
FROM requests r
JOIN accident_types acc ON r.accident_type_id = acc.accident_type_id
JOIN criticality_levels cl ON acc.criticality_level_id = cl.criticality_level_id
GROUP BY cl.criticality_level_name, acc.accident_type_name
HAVING COUNT(r.request_id) > 0
ORDER BY Количество_случаев DESC;


-- вложенные подзапросы (IN, ALL)


/* 1.1. Подзапрос с IN: заявки исполнителей из «Лифтовой службы» */
SELECT
    r.request_id,
    r.receipt_date,
    r.problem_location,
    ex.executor_full_name
FROM requests r
JOIN executors ex ON r.executor_id = ex.executor_id
WHERE r.executor_id IN (
    SELECT e.executor_id
    FROM executors e
    WHERE e.department_id = (
        SELECT d.department_id
        FROM departments d
        WHERE d.department_name = 'Лифтовая служба'
    )
)
ORDER BY r.receipt_date DESC;

/* 1.2. Подзапрос с ALL: работы дороже всех работ по заявке 400002 */
SELECT
    we.request_id,
    we.equipment_id,
    we.work_cost,
    we.work_description
FROM work_executions we
WHERE we.work_cost > ALL (
    SELECT we2.work_cost
    FROM work_executions we2
    WHERE we2.request_id = 400002
)
ORDER BY we.work_cost DESC;


-- функции управления потоком (IF, CASE)


/* 2.1. IF: выполнена ли работа в срок */
SELECT
    r.request_id,
    r.planned_due_date,
    we.actual_completion_date,
    IF(
        we.actual_completion_date IS NULL,
        'Не выполнена',
        IF(
            we.actual_completion_date <= r.planned_due_date,
            'В срок',
            'С просрочкой'
        )
    ) AS execution_status
FROM requests r
JOIN work_executions we ON r.request_id = we.request_id
ORDER BY r.request_id, we.equipment_id;

/* 2.2. CASE: категория стоимости работ */
SELECT
    we.request_id,
    we.equipment_id,
    we.work_cost,
    CASE
        WHEN we.work_cost < 3000 THEN 'Низкая'
        WHEN we.work_cost BETWEEN 3000 AND 8000 THEN 'Средняя'
        WHEN we.work_cost > 8000 THEN 'Высокая'
        ELSE 'Не определена'
    END AS cost_level
FROM work_executions we
ORDER BY we.work_cost DESC;

/* 2.3. CASE + IF: тип заявки и признак указания желаемого срока */
SELECT
    r.request_id,
    CASE
        WHEN r.accident_type_id IS NULL THEN 'Плановая'
        ELSE 'Аварийная'
    END AS request_kind,
    IF(r.desired_due_date IS NULL, 'Желаемый срок не указан', 'Желаемый срок указан') AS desired_due_flag,
    r.problem_location
FROM requests r
ORDER BY r.request_id;



-- представление (CREATE VIEW) и временное представление (WITH)


/* 3.1. CREATE VIEW: отчёт по выполненным работам */
CREATE OR REPLACE VIEW v_work_report AS
SELECT
    we.request_id,
    we.equipment_id,
    e.equipment_name,
    we.actual_completion_date,
    we.work_cost,
    ws.status_name
FROM work_executions we
JOIN equipment e ON we.equipment_id = e.equipment_id
JOIN work_statuses ws ON we.status_id = ws.status_id;

SELECT * FROM v_work_report ORDER BY work_cost DESC;

/* 3.2. WITH: суммарные затраты по зданиям */
WITH building_costs AS (
    SELECT
        b.building_id,
        b.building_name,
        COUNT(we.request_id) AS works_count,
        SUM(we.work_cost) AS total_cost
    FROM work_executions we
    JOIN requests r ON we.request_id = r.request_id
    JOIN buildings b ON r.building_id = b.building_id
    GROUP BY b.building_id, b.building_name
)
SELECT
    building_name,
    works_count,
    total_cost
FROM building_costs
WHERE total_cost > 5000
ORDER BY total_cost DESC;

/* 3.3. WITH: нагрузка и стоимость работ по исполнителям */
WITH executor_work AS (
    SELECT
        ex.executor_id,
        ex.executor_full_name,
        d.department_name,
        COUNT(we.request_id) AS works_count,
        SUM(we.work_cost) AS total_cost
    FROM executors ex
    JOIN departments d ON ex.department_id = d.department_id
    JOIN requests r ON ex.executor_id = r.executor_id
    JOIN work_executions we ON r.request_id = we.request_id
    GROUP BY ex.executor_id, ex.executor_full_name, d.department_name
)
SELECT *
FROM executor_work
ORDER BY total_cost DESC;


-- анализ и оптимизация запросов (EXPLAIN, CREATE INDEX)


EXPLAIN
SELECT
    r.request_id,
    req.requester_full_name,
    b.building_name
FROM requests r, requesters req, buildings b, request_categories c
WHERE r.requester_id = req.requester_id
  AND r.building_id = b.building_id
  AND r.category_id = c.category_id
  AND c.category_name = 'Аварийная'
ORDER BY r.receipt_date DESC;

CREATE INDEX idx_requests_date ON requests(receipt_date);
CREATE INDEX idx_requests_category ON requests(category_id);
CREATE INDEX idx_work_cost ON work_executions(work_cost);
CREATE INDEX idx_requests_building ON requests(building_id);

EXPLAIN
SELECT
    b.building_name,
    SUM(we.work_cost)
FROM work_executions we
JOIN requests r ON we.request_id = r.request_id
JOIN buildings b ON r.building_id = b.building_id
GROUP BY b.building_name
HAVING SUM(we.work_cost) > 5000;


-- механизм транзакций (START TRANSACTION)


START TRANSACTION;

UPDATE work_executions
SET status_id = 2
WHERE request_id = 400001 AND equipment_id = 500006;

UPDATE work_executions
SET work_cost = 130000.00
WHERE request_id = 400001 AND equipment_id = 500006;

SELECT
    request_id,
    equipment_id,
    work_cost,
    status_id
FROM work_executions
WHERE request_id = 400001 AND equipment_id = 500006;

COMMIT;


-- операторы PREPARE, EXECUTE, DEALLOCATE


PREPARE stmt_requests_by_executor FROM
'SELECT
    r.request_id,
    r.receipt_date,
    r.problem_location,
    p.priority_name,
    we.work_cost
FROM requests r
JOIN priorities p ON r.priority_id = p.priority_id
LEFT JOIN work_executions we ON r.request_id = we.request_id
WHERE r.executor_id = ?
  AND r.receipt_date BETWEEN ? AND ?
ORDER BY r.receipt_date DESC';

SET @executor = 200001;
SET @date_from = '2025-02-01';
SET @date_to = '2025-02-28';

EXECUTE stmt_requests_by_executor USING @executor, @date_from, @date_to;

DEALLOCATE PREPARE stmt_requests_by_executor;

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
  INSERT INTO work_statistics (calc_date, total_sum, avg_cost, max_cost, min_cost, works_count)
  VALUES (CURDATE(), v_sum, v_avg, v_max, v_min, v_count);

  -- просто показываем, что получилось
  SELECT * FROM work_statistics ORDER BY calc_date DESC LIMIT 1;
END //

DELIMITER ;
CALL calc_work_statistics();

--Добавление новой работы (простая)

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
AFTER DELETE ON work_executions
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

  read_loop: LOOP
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
SET category = CONCAT(UPPER(LEFT(category, 1)), LOWER(SUBSTRING(category, 2)));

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
CROSS JOIN stats s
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
           row_number() over (order by cost_num) as rn,
           count(*) over () as cnt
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
       dense_rank() over (order by cost_num desc) as rank_by_cost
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
