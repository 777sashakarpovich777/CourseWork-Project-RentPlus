-- =====================================================
-- База данных "АрендаПлюс: Прокат спортивного инвентаря"
-- Разработчик: Карпович Александр
-- =====================================================

-- Создание базы данных
CREATE DATABASE RentPlusDB;
GO

USE RentPlusDB;
GO

-- =====================================================
-- 1. Создание таблиц
-- =====================================================

-- 1.1 Таблица категорий инвентаря
CREATE TABLE Categories (
    category_id INT PRIMARY KEY IDENTITY(1,1),
    category_name NVARCHAR(100) NOT NULL UNIQUE,
    description NVARCHAR(500) NULL
);

-- 1.2 Таблица типов тарифов
CREATE TABLE TariffTypes (
    tariff_type_id INT PRIMARY KEY IDENTITY(1,1),
    tariff_name NVARCHAR(50) NOT NULL UNIQUE,
    multiplier DECIMAL(5,2) NOT NULL DEFAULT 1.0,
    description NVARCHAR(200) NULL
);

-- 1.3 Таблица каталога инвентаря
CREATE TABLE InventoryCatalog (
    catalog_id INT PRIMARY KEY IDENTITY(1,1),
    category_id INT NOT NULL FOREIGN KEY REFERENCES Categories(category_id),
    model_name NVARCHAR(200) NOT NULL,
    base_price DECIMAL(10,2) NOT NULL CHECK (base_price >= 0),
    deposit_amount DECIMAL(10,2) NOT NULL DEFAULT 0 CHECK (deposit_amount >= 0),
    replacement_cost DECIMAL(10,2) NOT NULL CHECK (replacement_cost >= 0),
    daily_maintenance_cost DECIMAL(10,2) NULL,
    is_active BIT NOT NULL DEFAULT 1,
    created_at DATETIME NOT NULL DEFAULT GETDATE()
);

-- 1.4 Таблица состояний инвентаря
CREATE TABLE InventoryStatuses (
    status_id INT PRIMARY KEY IDENTITY(1,1),
    status_name NVARCHAR(50) NOT NULL UNIQUE,
    is_available_for_rent BIT NOT NULL DEFAULT 0,
    description NVARCHAR(200) NULL
);

-- 1.5 Таблица физических единиц инвентаря
CREATE TABLE InventoryItems (
    item_id INT PRIMARY KEY IDENTITY(1,1),
    catalog_id INT NOT NULL FOREIGN KEY REFERENCES InventoryCatalog(catalog_id),
    serial_number NVARCHAR(100) NOT NULL UNIQUE,
    current_status_id INT NOT NULL FOREIGN KEY REFERENCES InventoryStatuses(status_id),
    purchase_date DATE NOT NULL,
    total_repair_cost DECIMAL(10,2) NOT NULL DEFAULT 0 CHECK (total_repair_cost >= 0),
    last_maintenance_date DATE NULL,
    notes NVARCHAR(500) NULL,
    created_at DATETIME NOT NULL DEFAULT GETDATE()
);

-- 1.6 Таблица клиентов
CREATE TABLE Clients (
    client_id INT PRIMARY KEY IDENTITY(1,1),
    first_name NVARCHAR(100) NOT NULL,
    last_name NVARCHAR(100) NOT NULL,
    patronymic NVARCHAR(100) NULL,
    passport_series NVARCHAR(10) NOT NULL,
    passport_number NVARCHAR(20) NOT NULL,
    phone NVARCHAR(20) NOT NULL,
    email NVARCHAR(100) NULL,
    registration_date DATE NOT NULL DEFAULT CAST(GETDATE() AS DATE),
    is_blocked BIT NOT NULL DEFAULT 0,
    notes NVARCHAR(500) NULL,
    CONSTRAINT UQ_Passport UNIQUE (passport_series, passport_number)
);

-- 1.7 Таблица договоров аренды
CREATE TABLE RentalContracts (
    rental_id INT PRIMARY KEY IDENTITY(1,1),
    contract_number NVARCHAR(50) NOT NULL UNIQUE,
    client_id INT NOT NULL FOREIGN KEY REFERENCES Clients(client_id),
    operator_name NVARCHAR(100) NULL,
    start_date DATETIME NOT NULL,
    planned_end_date DATETIME NOT NULL,
    actual_end_date DATETIME NULL,
    total_rental_cost DECIMAL(10,2) NOT NULL DEFAULT 0,
    total_deposit DECIMAL(10,2) NOT NULL DEFAULT 0,
    damage_fee DECIMAL(10,2) NOT NULL DEFAULT 0,
    final_amount DECIMAL(10,2) NULL,
    status NVARCHAR(30) NOT NULL DEFAULT 'active' CHECK (status IN ('active', 'completed', 'cancelled', 'overdue')),
    created_at DATETIME NOT NULL DEFAULT GETDATE(),
    CONSTRAINT CHK_Dates CHECK (planned_end_date > start_date),
    CONSTRAINT CHK_ActualEnd CHECK (actual_end_date IS NULL OR actual_end_date >= start_date)
);

-- 1.8 Таблица позиций договора
CREATE TABLE RentalContractItems (
    contract_item_id INT PRIMARY KEY IDENTITY(1,1),
    rental_id INT NOT NULL FOREIGN KEY REFERENCES RentalContracts(rental_id) ON DELETE CASCADE,
    item_id INT NOT NULL FOREIGN KEY REFERENCES InventoryItems(item_id),
    tariff_type_id INT NOT NULL FOREIGN KEY REFERENCES TariffTypes(tariff_type_id),
    rental_price_per_day DECIMAL(10,2) NOT NULL CHECK (rental_price_per_day >= 0),
    deposit_amount DECIMAL(10,2) NOT NULL DEFAULT 0,
    is_returned BIT NOT NULL DEFAULT 0,
    returned_at DATETIME NULL,
    damage_notes NVARCHAR(500) NULL,
    damage_fee DECIMAL(10,2) DEFAULT 0,
    CONSTRAINT UQ_RentalItem UNIQUE (rental_id, item_id)
);

-- 1.9 Таблица платежей
CREATE TABLE Payments (
    payment_id INT PRIMARY KEY IDENTITY(1,1),
    rental_id INT NOT NULL FOREIGN KEY REFERENCES RentalContracts(rental_id),
    payment_type NVARCHAR(30) NOT NULL CHECK (payment_type IN ('rental', 'deposit', 'fine', 'damage', 'refund')),
    amount DECIMAL(10,2) NOT NULL CHECK (amount >= 0),
    payment_date DATETIME NOT NULL DEFAULT GETDATE(),
    payment_method NVARCHAR(30) NULL CHECK (payment_method IN ('cash', 'card', 'online')),
    is_refunded BIT NOT NULL DEFAULT 0,
    notes NVARCHAR(300) NULL
);

-- 1.10 Таблица сервисных работ
CREATE TABLE ServiceRecords (
    service_id INT PRIMARY KEY IDENTITY(1,1),
    item_id INT NOT NULL FOREIGN KEY REFERENCES InventoryItems(item_id),
    service_date DATE NOT NULL DEFAULT CAST(GETDATE() AS DATE),
    issue_description NVARCHAR(500) NOT NULL,
    parts_used NVARCHAR(500) NULL,
    labor_cost DECIMAL(10,2) NOT NULL DEFAULT 0,
    parts_cost DECIMAL(10,2) NOT NULL DEFAULT 0,
    total_cost AS (labor_cost + parts_cost) PERSISTED,
    service_completed BIT NOT NULL DEFAULT 0,
    completed_date DATE NULL,
    notes NVARCHAR(500) NULL
);

-- =====================================================
-- 2. Создание индексов
-- =====================================================

CREATE NONCLUSTERED INDEX IX_RentalContracts_Dates 
ON RentalContracts(start_date, planned_end_date) INCLUDE (status, rental_id);

CREATE NONCLUSTERED INDEX IX_RentalContracts_Client_Status 
ON RentalContracts(client_id, status) INCLUDE (start_date, planned_end_date);

CREATE NONCLUSTERED INDEX IX_RentalContractItems_Returned 
ON RentalContractItems(item_id, is_returned) INCLUDE (rental_id);

CREATE NONCLUSTERED INDEX IX_InventoryItems_Status 
ON InventoryItems(current_status_id, catalog_id) INCLUDE (serial_number);

CREATE NONCLUSTERED INDEX IX_Clients_Phone ON Clients(phone);
CREATE NONCLUSTERED INDEX IX_Clients_Passport ON Clients(passport_series, passport_number);
CREATE NONCLUSTERED INDEX IX_ServiceRecords_Item ON ServiceRecords(item_id, service_completed);

-- =====================================================
-- 3. Представление для текущей загрузки инвентаря
-- =====================================================
GO
CREATE VIEW vw_CurrentInventoryLoad AS
SELECT 
    ii.item_id,
    ic.model_name,
    c.category_name,
    s.status_name,
    CASE 
        WHEN rc.rental_id IS NOT NULL AND rc.actual_end_date IS NULL 
            THEN rc.contract_number 
        ELSE NULL 
    END AS current_contract,
    CASE 
        WHEN rc.rental_id IS NOT NULL AND rc.actual_end_date IS NULL 
            THEN rc.start_date 
        ELSE NULL 
    END AS rented_from,
    CASE 
        WHEN rc.rental_id IS NOT NULL AND rc.actual_end_date IS NULL 
            THEN rc.planned_end_date 
        ELSE NULL 
    END AS expected_return,
    CASE 
        WHEN sr.service_id IS NOT NULL AND sr.service_completed = 0 
            THEN 'in_service' 
        ELSE NULL 
    END AS service_status
FROM InventoryItems ii
JOIN InventoryStatuses s ON ii.current_status_id = s.status_id
JOIN InventoryCatalog ic ON ii.catalog_id = ic.catalog_id
JOIN Categories c ON ic.category_id = c.category_id
LEFT JOIN RentalContractItems rci ON ii.item_id = rci.item_id AND rci.is_returned = 0
LEFT JOIN RentalContracts rc ON rci.rental_id = rc.rental_id AND rc.actual_end_date IS NULL
LEFT JOIN ServiceRecords sr ON ii.item_id = sr.item_id AND sr.service_completed = 0;
GO

-- =====================================================
-- 4. Хранимая процедура "Оформление возврата"
-- =====================================================
GO
CREATE PROCEDURE sp_ProcessReturn
    @rental_id INT,
    @actual_return_date DATETIME,
    @damage_fee DECIMAL(10,2) = 0,
    @damage_notes NVARCHAR(500) = NULL,
    @operator_name NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        BEGIN TRANSACTION;

        DECLARE @planned_end_date DATETIME, @total_rental_cost DECIMAL(10,2), @total_deposit DECIMAL(10,2);
        SELECT @planned_end_date = planned_end_date, @total_rental_cost = total_rental_cost, @total_deposit = total_deposit
        FROM RentalContracts WHERE rental_id = @rental_id;

        UPDATE RentalContracts
        SET actual_end_date = @actual_return_date,
            damage_fee = @damage_fee,
            final_amount = @total_rental_cost + @damage_fee - @total_deposit,
            status = 'completed'
        WHERE rental_id = @rental_id;

        UPDATE RentalContractItems
        SET is_returned = 1,
            returned_at = @actual_return_date,
            damage_fee = @damage_fee,
            damage_notes = @damage_notes
        WHERE rental_id = @rental_id AND is_returned = 0;

        IF @actual_return_date > @planned_end_date
        BEGIN
            DECLARE @days_overdue INT = DATEDIFF(DAY, @planned_end_date, @actual_return_date);
            DECLARE @late_fee DECIMAL(10,2) = @days_overdue * 50;
            INSERT INTO Payments (rental_id, payment_type, amount, payment_method, notes)
            VALUES (@rental_id, 'fine', @late_fee, 'cash', CONCAT('Штраф за просрочку на ', @days_overdue, ' дней'));
        END;

        DECLARE @item_id INT, @status_need_inspection INT = (SELECT status_id FROM InventoryStatuses WHERE status_name = 'need_inspection');
        DECLARE @status_available INT = (SELECT status_id FROM InventoryStatuses WHERE status_name = 'available');
        
        DECLARE item_cursor CURSOR FOR
            SELECT item_id FROM RentalContractItems WHERE rental_id = @rental_id;
        
        OPEN item_cursor;
        FETCH NEXT FROM item_cursor INTO @item_id;
        
        WHILE @@FETCH_STATUS = 0
        BEGIN
            IF @damage_fee > 0
                UPDATE InventoryItems SET current_status_id = @status_need_inspection WHERE item_id = @item_id;
            ELSE
                UPDATE InventoryItems SET current_status_id = @status_available WHERE item_id = @item_id;
            
            FETCH NEXT FROM item_cursor INTO @item_id;
        END;
        
        CLOSE item_cursor;
        DEALLOCATE item_cursor;

        COMMIT TRANSACTION;
        
        SELECT 
            @total_rental_cost AS rental_cost,
            @damage_fee AS damage_fee,
            CASE WHEN @actual_return_date > @planned_end_date THEN DATEDIFF(DAY, @planned_end_date, @actual_return_date) * 50 ELSE 0 END AS late_fee,
            @total_rental_cost + @damage_fee + CASE WHEN @actual_return_date > @planned_end_date THEN DATEDIFF(DAY, @planned_end_date, @actual_return_date) * 50 ELSE 0 END - @total_deposit AS total_to_pay;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0
            ROLLBACK TRANSACTION;
        THROW;
    END CATCH
END;
GO

-- =====================================================
-- 5. Триггер для автоматического списания при превышении стоимости ремонта
-- =====================================================
GO
CREATE TRIGGER trg_CheckRepairCostForWriteOff
ON ServiceRecords
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    
    DECLARE @item_id INT, @total_repair DECIMAL(10,2), @replacement_cost DECIMAL(10,2);
    DECLARE @status_writeoff INT = (SELECT status_id FROM InventoryStatuses WHERE status_name = 'written_off');
    DECLARE @status_candidate INT = (SELECT status_id FROM InventoryStatuses WHERE status_name = 'candidate_for_writeoff');
    
    DECLARE rep_cursor CURSOR FOR
        SELECT DISTINCT i.item_id
        FROM inserted ins
        JOIN InventoryItems i ON ins.item_id = i.item_id;
    
    OPEN rep_cursor;
    FETCH NEXT FROM rep_cursor INTO @item_id;
    
    WHILE @@FETCH_STATUS = 0
    BEGIN
        UPDATE InventoryItems
        SET total_repair_cost = (
            SELECT ISNULL(SUM(total_cost), 0)
            FROM ServiceRecords
            WHERE item_id = @item_id AND service_completed = 1
        )
        WHERE item_id = @item_id;
        
        SELECT @total_repair = total_repair_cost, @replacement_cost = ic.replacement_cost
        FROM InventoryItems ii
        JOIN InventoryCatalog ic ON ii.catalog_id = ic.catalog_id
        WHERE ii.item_id = @item_id;
        
        IF @total_repair > @replacement_cost * 0.5 AND @replacement_cost > 0
        BEGIN
            IF EXISTS (SELECT 1 FROM InventoryItems WHERE item_id = @item_id AND current_status_id NOT IN (@status_writeoff, @status_candidate))
            BEGIN
                UPDATE InventoryItems SET current_status_id = @status_candidate WHERE item_id = @item_id;
            END
        END
        
        FETCH NEXT FROM rep_cursor INTO @item_id;
    END;
    
    CLOSE rep_cursor;
    DEALLOCATE rep_cursor;
END;
GO

-- 1.11 Таблица пользователей системы
CREATE TABLE Users (
    user_id INT PRIMARY KEY IDENTITY(1,1),
    login NVARCHAR(50) NOT NULL UNIQUE,
    password NVARCHAR(100) NOT NULL,
    role NVARCHAR(50) NOT NULL DEFAULT N'Пользователь',
    client_id INT NULL FOREIGN KEY REFERENCES Clients(client_id)
);

-- =====================================================
-- 6. Заполнение справочных таблиц
-- =====================================================

INSERT INTO InventoryStatuses (status_name, is_available_for_rent, description) VALUES
('available', 1, 'Готов к выдаче'),
('in_rental', 0, 'В аренде'),
('under_maintenance', 0, 'На обслуживании'),
('need_inspection', 0, 'Требует осмотра'),
('candidate_for_writeoff', 0, 'Кандидат на списание'),
('written_off', 0, 'Списан');

INSERT INTO TariffTypes (tariff_name, multiplier, description) VALUES
('Посуточный', 1.0, 'Стандартная суточная аренда'),
('Почасовой', 0.1, 'Аренда с почасовой оплатой'),
('Недельный', 5.0, 'Аренда на 7 дней со скидкой'),
('Сезонный', 50.0, 'Сезонная аренда'),
('На выходные', 2.5, 'Аренда на выходные дни');

INSERT INTO Categories (category_name, description) VALUES
('Велосипеды', 'Горные, шоссейные и городские велосипеды'),
('Горнолыжное снаряжение', 'Лыжи, сноуборды, ботинки');

-- =====================================================
-- 7. Создание ролей и пользователей
-- =====================================================

CREATE ROLE Пользователь;
CREATE ROLE Администратор;

GRANT SELECT ON Categories TO Пользователь;
GRANT SELECT ON InventoryCatalog TO Пользователь;
GRANT SELECT ON InventoryItems TO Пользователь;
GRANT SELECT ON InventoryStatuses TO Пользователь;
GRANT SELECT ON TariffTypes TO Пользователь;
GRANT SELECT ON vw_CurrentInventoryLoad TO Пользователь;
GRANT INSERT, UPDATE ON Clients TO Пользователь;
GRANT INSERT ON RentalContracts TO Пользователь;
GRANT INSERT ON RentalContractItems TO Пользователь;
GRANT SELECT, UPDATE ON RentalContracts TO Пользователь;

GRANT SELECT, INSERT, UPDATE, DELETE ON Categories TO Администратор;
GRANT SELECT, INSERT, UPDATE, DELETE ON TariffTypes TO Администратор;
GRANT SELECT, INSERT, UPDATE, DELETE ON InventoryCatalog TO Администратор;
GRANT SELECT, INSERT, UPDATE, DELETE ON InventoryStatuses TO Администратор;
GRANT SELECT, INSERT, UPDATE, DELETE ON InventoryItems TO Администратор;
GRANT SELECT, INSERT, UPDATE, DELETE ON Clients TO Администратор;
GRANT SELECT, INSERT, UPDATE, DELETE ON RentalContracts TO Администратор;
GRANT SELECT, INSERT, UPDATE, DELETE ON RentalContractItems TO Администратор;
GRANT SELECT, INSERT, UPDATE, DELETE ON Payments TO Администратор;
GRANT SELECT, INSERT, UPDATE, DELETE ON ServiceRecords TO Администратор;
GRANT EXECUTE ON sp_ProcessReturn TO Администратор;
GRANT SELECT ON vw_CurrentInventoryLoad TO Администратор;

PRINT 'База данных RentPlusDB успешно создана!';
PRINT 'Созданы роли: Пользователь, Администратор';

SELECT * FROM Clients;

USE RentPlusDB;
GO

-- =====================================================
-- Очистка таблиц в правильном порядке (сначала дочерние)
-- =====================================================
DELETE FROM ServiceRecords;
DELETE FROM Payments;
DELETE FROM RentalContractItems;
DELETE FROM RentalContracts;
DELETE FROM Users;
DELETE FROM InventoryItems;
DELETE FROM InventoryCatalog;
DELETE FROM Clients;
DELETE FROM Categories;
DELETE FROM TariffTypes;
DELETE FROM InventoryStatuses;
GO

-- Сброс Identity
DBCC CHECKIDENT ('Categories', RESEED, 0);
DBCC CHECKIDENT ('TariffTypes', RESEED, 0);
DBCC CHECKIDENT ('InventoryStatuses', RESEED, 0);
DBCC CHECKIDENT ('InventoryCatalog', RESEED, 0);
DBCC CHECKIDENT ('InventoryItems', RESEED, 0);
DBCC CHECKIDENT ('Clients', RESEED, 0);
DBCC CHECKIDENT ('RentalContracts', RESEED, 0);
DBCC CHECKIDENT ('RentalContractItems', RESEED, 0);
DBCC CHECKIDENT ('Payments', RESEED, 0);
DBCC CHECKIDENT ('ServiceRecords', RESEED, 0);
DBCC CHECKIDENT ('Users', RESEED, 0);
GO

-- 1. Заполнение Categories (категории инвентаря)
INSERT INTO Categories (category_name, description) VALUES
('Велосипеды', 'Горные, шоссейные и городские велосипеды'),
('Горнолыжное снаряжение', 'Лыжи, сноуборды, ботинки'),
('Самокаты', 'Электрические и обычные самокаты'),
('Роликовые коньки', 'Ролики для взрослых и детей'),
('Теннисные ракетки', 'Ракетки для большого тенниса'),
('Скейтборды', 'Скейты для трюков и прогулок'),
('Туристическое снаряжение', 'Палатки, рюкзаки, спальники'),
('Водный спорт', 'Весла, жилеты, гидрокостюмы'),
('Фитнес оборудование', 'Коврики, гантели, эспандеры'),
('Детские товары', 'Санки, ледянки, беговелы');
GO

-- 2. Заполнение TariffTypes (типы тарифов)
INSERT INTO TariffTypes (tariff_name, multiplier, description) VALUES
('Посуточный', 1.0, 'Стандартная суточная аренда'),
('Почасовой', 0.1, 'Аренда с почасовой оплатой'),
('Недельный', 5.0, 'Аренда на 7 дней со скидкой'),
('Сезонный', 50.0, 'Сезонная аренда'),
('На выходные', 2.5, 'Аренда на выходные дни'),
('Месячный', 20.0, 'Аренда на 30 дней с большой скидкой');
GO

-- 3. Заполнение InventoryStatuses (состояния инвентаря)
INSERT INTO InventoryStatuses (status_name, is_available_for_rent, description) VALUES
('available', 1, 'Готов к выдаче'),
('in_rental', 0, 'В аренде'),
('under_maintenance', 0, 'На обслуживании'),
('need_inspection', 0, 'Требует осмотра'),
('candidate_for_writeoff', 0, 'Кандидат на списание'),
('written_off', 0, 'Списан');
GO

-- 4. Заполнение InventoryCatalog (каталог инвентаря)
INSERT INTO InventoryCatalog (category_id, model_name, base_price, deposit_amount, replacement_cost, daily_maintenance_cost, is_active) VALUES
(1, 'Stels Navigator 700', 500.00, 3000.00, 15000.00, 50.00, 1),
(1, 'Trek FX 3 Disc', 800.00, 5000.00, 25000.00, 80.00, 1),
(1, 'Giant Escape 3', 600.00, 4000.00, 20000.00, 60.00, 1),
(1, 'Merida Crossway 100', 550.00, 3500.00, 18000.00, 55.00, 1),
(2, 'Atomic Redster S9', 1200.00, 10000.00, 45000.00, 120.00, 1),
(2, 'Salomon S/Force 7', 1000.00, 8000.00, 35000.00, 100.00, 1),
(2, 'Burton Custom Smalls', 1500.00, 12000.00, 50000.00, 150.00, 1),
(3, 'Xiaomi Mi Electric Scooter 3', 700.00, 5000.00, 22000.00, 70.00, 1),
(3, 'Kugoo Kirin S3', 650.00, 4500.00, 20000.00, 65.00, 1),
(4, 'Rollerblade Zetrablade', 400.00, 2000.00, 10000.00, 40.00, 1),
(5, 'Head Graphene 360+', 350.00, 1500.00, 8000.00, 35.00, 1),
(6, 'Santa Cruz Classic Dot', 300.00, 2000.00, 9000.00, 30.00, 1),
(7, 'Tramp 2-person tent', 500.00, 3000.00, 12000.00, 50.00, 1),
(8, 'Helly Hansen Vest', 250.00, 1000.00, 5000.00, 25.00, 1),
(9, 'Yoga Mat Pro', 100.00, 500.00, 2000.00, 10.00, 1),
(10, 'Sledge Kids', 200.00, 1000.00, 4000.00, 20.00, 1);
GO

-- 5. Заполнение InventoryItems (физические единицы инвентаря)
INSERT INTO InventoryItems (catalog_id, serial_number, current_status_id, purchase_date, total_repair_cost, last_maintenance_date, notes) VALUES
-- Велосипеды (категория 1)
(1, 'SN-2024-001-ABC', 1, '2024-01-15', 0.00, '2024-11-01', 'Велосипед в отличном состоянии'),
(1, 'SN-2024-002-ABC', 1, '2024-01-20', 0.00, '2024-11-01', NULL),
(1, 'SN-2024-003-ABC', 2, '2024-01-25', 0.00, '2024-10-25', 'В аренде у клиента Иванова'),
(2, 'SN-2024-004-TRK', 1, '2024-02-10', 0.00, '2024-11-05', NULL),
(2, 'SN-2024-005-TRK', 3, '2024-02-15', 850.00, '2024-10-20', 'На плановом ТО'),
(3, 'SN-2024-006-GNT', 1, '2024-03-01', 0.00, '2024-11-02', NULL),
(4, 'SN-2024-007-MRD', 1, '2024-03-10', 0.00, '2024-10-28', NULL),
-- Горнолыжное снаряжение (категория 2)
(5, 'SN-2024-008-ATM', 1, '2024-09-01', 0.00, '2024-10-15', 'Сезон 2024/2025'),
(5, 'SN-2024-009-ATM', 1, '2024-09-05', 0.00, '2024-10-15', NULL),
(6, 'SN-2024-010-SLM', 1, '2024-09-10', 120.00, '2024-10-20', 'Требуется смазка'),
(6, 'SN-2024-011-SLM', 2, '2024-09-15', 0.00, '2024-10-25', 'В аренде'),
(7, 'SN-2024-012-BRT', 1, '2024-09-20', 0.00, '2024-11-01', NULL),
-- Самокаты (категория 3)
(8, 'SN-2024-013-XIA', 1, '2024-04-01', 0.00, '2024-11-05', NULL),
(8, 'SN-2024-014-XIA', 2, '2024-04-05', 0.00, '2024-11-01', 'В аренде'),
(9, 'SN-2024-015-KUG', 3, '2024-04-10', 1500.00, '2024-10-15', 'Ремонт двигателя'),
(9, 'SN-2024-016-KUG', 1, '2024-04-15', 0.00, '2024-11-03', NULL),
-- Роликовые коньки (категория 4)
(10, 'SN-2024-017-ROL', 1, '2024-05-01', 0.00, '2024-10-20', 'Размер 42'),
(10, 'SN-2024-018-ROL', 1, '2024-05-01', 0.00, '2024-10-20', 'Размер 44'),
-- Теннисные ракетки (категория 5)
(11, 'SN-2024-019-HED', 1, '2024-06-01', 0.00, '2024-11-01', 'Профессиональная'),
(11, 'SN-2024-020-HED', 1, '2024-06-05', 0.00, '2024-11-01', 'Любительская'),
-- Скейтборды (категория 6)
(12, 'SN-2024-021-SAN', 1, '2024-06-10', 0.00, '2024-10-25', NULL),
(12, 'SN-2024-022-SAN', 1, '2024-06-15', 0.00, '2024-10-25', NULL),
-- Туристическое снаряжение (категория 7)
(13, 'SN-2024-023-TRP', 1, '2024-07-01', 0.00, '2024-11-05', 'Палатка 2-х местная'),
(13, 'SN-2024-024-TRP', 1, '2024-07-05', 0.00, '2024-11-05', NULL),
-- Водный спорт (категория 8)
(14, 'SN-2024-025-HLY', 1, '2024-07-10', 0.00, '2024-10-20', 'Размер M'),
(14, 'SN-2024-026-HLY', 1, '2024-07-15', 0.00, '2024-10-20', 'Размер L'),
-- Фитнес оборудование (категория 9)
(15, 'SN-2024-027-YOG', 1, '2024-08-01', 0.00, '2024-11-01', 'Коврик 6мм'),
(15, 'SN-2024-028-YOG', 1, '2024-08-05', 0.00, '2024-11-01', 'Коврик 8мм'),
-- Детские товары (категория 10)
(16, 'SN-2024-029-SLD', 1, '2024-09-01', 0.00, '2024-10-25', 'Для детей 3-6 лет'),
(16, 'SN-2024-030-SLD', 1, '2024-09-05', 0.00, '2024-10-25', 'Для детей 6-10 лет');
GO

-- 6. Заполнение Clients (клиенты)
INSERT INTO Clients (first_name, last_name, patronymic, passport_series, passport_number, phone, email, registration_date, is_blocked, notes) VALUES
('Иван', 'Иванов', 'Петрович', '4501', '123456', '+7-916-123-45-67', 'ivanov@example.com', '2024-01-10', 0, 'Постоянный клиент'),
('Петр', 'Петров', 'Сидорович', '4502', '234567', '+7-915-234-56-78', 'petrov@example.com', '2024-01-15', 0, NULL),
('Мария', 'Сидорова', 'Ивановна', '4503', '345678', '+7-910-345-67-89', 'maria@example.com', '2024-02-01', 0, 'Любит велоспорт'),
('Алексей', 'Козлов', 'Дмитриевич', '4504', '456789', '+7-925-456-78-90', 'kozlov@example.com', '2024-02-10', 1, 'Заблокирован за неуплату'),
('Елена', 'Новикова', 'Андреевна', '4505', '567890', '+7-926-567-89-01', 'elena@example.com', '2024-02-15', 0, 'Новый клиент'),
('Дмитрий', 'Морозов', 'Сергеевич', '4506', '678901', '+7-916-678-90-12', 'morozov@example.com', '2024-03-01', 0, NULL),
('Анна', 'Волкова', 'Павловна', '4507', '789012', '+7-915-789-01-23', 'volkova@example.com', '2024-03-10', 0, 'Предпочитает горные лыжи'),
('Сергей', 'Зайцев', 'Игоревич', '4508', '890123', '+7-910-890-12-34', 'zaitsev@example.com', '2024-03-20', 0, 'Часто берет самокаты'),
('Ольга', 'Соколова', 'Владимировна', '4509', '901234', '+7-925-901-23-45', 'sokolova@example.com', '2024-04-01', 0, 'Берет инвентарь для детей'),
('Артем', 'Кузнецов', 'Александрович', '4510', '012345', '+7-926-012-34-56', 'kuznetsov@example.com', '2024-04-15', 0, 'Экстремал');
GO

-- 7. Заполнение RentalContracts (договоры аренды)
INSERT INTO RentalContracts (contract_number, client_id, operator_name, start_date, planned_end_date, actual_end_date, total_rental_cost, total_deposit, damage_fee, final_amount, status, created_at) VALUES
('RENT-2024-001', 1, 'Ирина Оператор', '2024-11-01 10:00:00', '2024-11-03 10:00:00', '2024-11-03 09:30:00', 1500.00, 3000.00, 0.00, -1500.00, 'completed', '2024-10-25 14:30:00'),
('RENT-2024-002', 2, 'Ирина Оператор', '2024-11-05 12:00:00', '2024-11-07 12:00:00', '2024-11-07 13:00:00', 1600.00, 4000.00, 500.00, -1900.00, 'completed', '2024-11-01 09:00:00'),
('RENT-2024-003', 3, 'Михаил Админ', '2024-11-10 09:00:00', '2024-11-15 09:00:00', NULL, 3000.00, 5000.00, 0.00, NULL, 'active', '2024-11-08 16:20:00'),
('RENT-2024-004', 5, 'Ирина Оператор', '2024-11-12 14:00:00', '2024-11-14 14:00:00', NULL, 1400.00, 2000.00, 0.00, NULL, 'active', '2024-11-10 10:15:00'),
('RENT-2024-005', 6, 'Михаил Админ', '2024-11-15 11:00:00', '2024-11-20 11:00:00', NULL, 3500.00, 5000.00, 0.00, NULL, 'active', '2024-11-12 08:45:00'),
('RENT-2024-006', 4, 'Ирина Оператор', '2024-10-20 10:00:00', '2024-10-22 10:00:00', '2024-10-22 11:30:00', 1200.00, 2000.00, 1500.00, 700.00, 'completed', '2024-10-18 12:00:00'),
('RENT-2024-007', 7, 'Михаил Админ', '2024-11-08 09:00:00', '2024-11-12 09:00:00', '2024-11-12 10:00:00', 4800.00, 8000.00, 0.00, -3200.00, 'completed', '2024-11-05 13:30:00'),
('RENT-2024-008', 8, 'Ирина Оператор', '2024-11-18 15:00:00', '2024-11-20 15:00:00', NULL, 1300.00, 2000.00, 0.00, NULL, 'active', '2024-11-15 09:00:00'),
('RENT-2024-009', 9, 'Михаил Админ', '2024-10-25 09:00:00', '2024-10-27 09:00:00', '2024-10-27 10:00:00', 400.00, 1000.00, 0.00, -600.00, 'completed', '2024-10-23 14:00:00'),
('RENT-2024-010', 10, 'Ирина Оператор', '2024-11-20 10:00:00', '2024-11-25 10:00:00', NULL, 5000.00, 10000.00, 0.00, NULL, 'active', '2024-11-17 11:30:00');
GO

-- 8. Заполнение RentalContractItems (позиции договоров)
INSERT INTO RentalContractItems (rental_id, item_id, tariff_type_id, rental_price_per_day, deposit_amount, is_returned, returned_at, damage_notes, damage_fee) VALUES
-- RENT-2024-001 (завершен, без повреждений)
(1, 1, 1, 500.00, 3000.00, 1, '2024-11-03 09:30:00', NULL, 0.00),
-- RENT-2024-002 (завершен, с повреждениями)
(2, 3, 1, 800.00, 4000.00, 1, '2024-11-07 13:00:00', 'Царапина на раме', 500.00),
-- RENT-2024-003 (активен)
(3, 6, 1, 600.00, 5000.00, 0, NULL, NULL, 0.00),
(3, 7, 1, 550.00, 4000.00, 0, NULL, NULL, 0.00),
-- RENT-2024-004 (активен)
(4, 17, 1, 400.00, 2000.00, 0, NULL, NULL, 0.00),
-- RENT-2024-005 (активен)
(5, 13, 1, 700.00, 5000.00, 0, NULL, NULL, 0.00),
(5, 14, 1, 700.00, 5000.00, 0, NULL, NULL, 0.00),
-- RENT-2024-006 (завершен, штраф)
(6, 9, 1, 1200.00, 5000.00, 1, '2024-10-22 11:30:00', 'Поломка крепления', 1500.00),
-- RENT-2024-007 (завершен)
(7, 5, 1, 1200.00, 8000.00, 1, '2024-11-12 10:00:00', NULL, 0.00),
-- RENT-2024-008 (активен)
(8, 26, 1, 250.00, 1000.00, 0, NULL, NULL, 0.00),
-- RENT-2024-009 (завершен)
(9, 29, 1, 200.00, 1000.00, 1, '2024-10-27 10:00:00', NULL, 0.00),
-- RENT-2024-010 (активен)
(10, 8, 1, 1000.00, 10000.00, 0, NULL, NULL, 0.00);
GO

-- 9. Заполнение Payments (платежи)
INSERT INTO Payments (rental_id, payment_type, amount, payment_date, payment_method, is_refunded, notes) VALUES
(1, 'deposit', 3000.00, '2024-11-01 09:50:00', 'card', 1, 'Залог возвращен'),
(1, 'rental', 1500.00, '2024-11-01 09:55:00', 'card', 0, 'Оплата аренды'),
(2, 'deposit', 4000.00, '2024-11-05 11:50:00', 'cash', 0, 'Залог частично удержан'),
(2, 'rental', 1600.00, '2024-11-05 11:55:00', 'cash', 0, 'Оплата аренды'),
(3, 'deposit', 9000.00, '2024-11-10 08:50:00', 'card', 0, 'Залог за 2 велосипеда'),
(3, 'rental', 3000.00, '2024-11-10 08:55:00', 'card', 0, 'Оплата аренды'),
(4, 'deposit', 2000.00, '2024-11-12 13:50:00', 'card', 0, 'Залог за ролики'),
(4, 'rental', 1400.00, '2024-11-12 13:55:00', 'card', 0, 'Оплата аренды'),
(5, 'deposit', 10000.00, '2024-11-15 10:50:00', 'cash', 0, 'Залог за 2 самоката'),
(5, 'rental', 3500.00, '2024-11-15 10:55:00', 'cash', 0, 'Оплата аренды'),
(6, 'deposit', 5000.00, '2024-10-20 09:30:00', 'card', 0, 'Залог за лыжи'),
(6, 'rental', 1200.00, '2024-10-20 09:35:00', 'card', 0, 'Оплата аренды'),
(7, 'deposit', 8000.00, '2024-11-08 08:30:00', 'card', 1, 'Залог возвращен полностью'),
(7, 'rental', 4800.00, '2024-11-08 08:35:00', 'card', 0, 'Оплата аренды'),
(8, 'deposit', 1000.00, '2024-11-18 14:50:00', 'cash', 0, 'Залог за беговел'),
(8, 'rental', 500.00, '2024-11-18 14:55:00', 'cash', 0, 'Оплата аренды'),
(9, 'deposit', 1000.00, '2024-10-25 08:50:00', 'card', 1, 'Залог возвращен'),
(9, 'rental', 400.00, '2024-10-25 08:55:00', 'card', 0, 'Оплата аренды'),
(10, 'deposit', 10000.00, '2024-11-20 09:30:00', 'card', 0, 'Залог за лыжи'),
(10, 'rental', 5000.00, '2024-11-20 09:35:00', 'card', 0, 'Оплата аренды');
GO

-- 10. Заполнение ServiceRecords (сервисные работы)
INSERT INTO ServiceRecords (item_id, service_date, issue_description, parts_used, labor_cost, parts_cost, service_completed, completed_date, notes) VALUES
(5, '2024-10-20', 'Замена тормозных колодок', 'Колодки дисковые Shimano', 500.00, 350.00, 1, '2024-10-22', 'Работа выполнена'),
(5, '2024-11-05', 'Регулировка переключателя скоростей', NULL, 300.00, 0.00, 1, '2024-11-06', 'Настройка выполнена'),
(9, '2024-10-25', 'Смазка цепи и осмотр', 'Смазка для цепи', 200.00, 50.00, 1, '2024-10-25', 'ТО'),
(15, '2024-11-01', 'Не работает двигатель', 'Двигатель 350W', 1500.00, 3500.00, 0, NULL, 'В работе, ждем запчасти'),
(11, '2024-11-08', 'Царапины и вмятины', 'Покраска', 1000.00, 500.00, 1, '2024-11-10', 'Восстановление'),
(19, '2024-11-12', 'Замена колес', 'Колеса 8 дюймов', 400.00, 800.00, 0, NULL, 'Ждем запчасти'),
(17, '2024-10-30', 'Замена подшипников', 'Подшипники ABEC-7', 300.00, 200.00, 1, '2024-11-01', NULL),
(18, '2024-11-15', 'Общий осмотр и смазка', 'Смазка', 200.00, 100.00, 0, NULL, NULL),
(23, '2024-11-03', 'Повреждение руля', 'Новый руль', 500.00, 800.00, 1, '2024-11-06', 'Замена выполнена'),
(28, '2024-11-10', 'Скрип при движении', 'Смазка, регулировка', 300.00, 0.00, 1, '2024-11-11', NULL),
(2, '2024-11-18', 'Проколотая камера', 'Новая камера', 200.00, 150.00, 1, '2024-11-18', 'Замена камеры'),
(25, '2024-11-20', 'Требуется смазка', 'Смазка силиконовая', 150.00, 50.00, 0, NULL, 'Плановое ТО');
GO

-- 11. Заполнение Users (пользователи системы)
INSERT INTO Users (login, password, role, client_id) VALUES
('admin', 'admin123', 'Администратор', NULL),
('operator_irina', 'pass123', 'Администратор', NULL),
('operator_mikhail', 'pass456', 'Администратор', NULL),
('ivanov_i', 'user123', 'Пользователь', 1),
('petrov_p', 'user456', 'Пользователь', 2),
('sidorova_m', 'user789', 'Пользователь', 3);
GO

-- Проверка заполнения
PRINT '=========================================';
PRINT 'Проверка заполнения таблиц:';
PRINT '=========================================';

SELECT 'Categories' AS TableName, COUNT(*) AS RecordCount FROM Categories
UNION ALL
SELECT 'TariffTypes', COUNT(*) FROM TariffTypes
UNION ALL
SELECT 'InventoryStatuses', COUNT(*) FROM InventoryStatuses
UNION ALL
SELECT 'InventoryCatalog', COUNT(*) FROM InventoryCatalog
UNION ALL
SELECT 'InventoryItems', COUNT(*) FROM InventoryItems
UNION ALL
SELECT 'Clients', COUNT(*) FROM Clients
UNION ALL
SELECT 'RentalContracts', COUNT(*) FROM RentalContracts
UNION ALL
SELECT 'RentalContractItems', COUNT(*) FROM RentalContractItems
UNION ALL
SELECT 'Payments', COUNT(*) FROM Payments
UNION ALL
SELECT 'ServiceRecords', COUNT(*) FROM ServiceRecords
UNION ALL
SELECT 'Users', COUNT(*) FROM Users;

PRINT '=========================================';
PRINT 'База данных успешно заполнена!';
PRINT '=========================================';

-- Дополнительная проверка: показать несколько записей для наглядности
PRINT '';
PRINT 'Примеры данных:';
PRINT '';

SELECT TOP 5 category_id, category_name FROM Categories ORDER BY category_id;
SELECT TOP 5 tariff_type_id, tariff_name, multiplier FROM TariffTypes ORDER BY tariff_type_id;
SELECT TOP 5 status_id, status_name, is_available_for_rent FROM InventoryStatuses ORDER BY status_id;
SELECT TOP 5 catalog_id, model_name, base_price FROM InventoryCatalog ORDER BY catalog_id;
SELECT TOP 5 item_id, serial_number, current_status_id FROM InventoryItems ORDER BY item_id;
SELECT TOP 5 client_id, last_name, first_name, phone FROM Clients ORDER BY client_id;
SELECT TOP 5 rental_id, contract_number, status FROM RentalContracts ORDER BY rental_id;
GO