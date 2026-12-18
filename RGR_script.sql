-- ============================================================
-- Справочные таблицы схемы ref
-- ============================================================
CREATE TABLE IF NOT EXISTS ref.типы_устройств (
    идентификатор_типа   BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    код_типа             VARCHAR(30)  UNIQUE NOT NULL,
    название_типа        VARCHAR(100) NOT NULL,
    производитель        VARCHAR(100) NOT NULL
);

CREATE TABLE IF NOT EXISTS ref.версии_приложения (
    идентификатор_версии BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    номер_версии         VARCHAR(20)  UNIQUE NOT NULL,
    дата_выпуска         DATE         NOT NULL,
    статус_поддержки     VARCHAR(20)  NOT NULL
        CHECK (статус_поддержки IN ('активна', 'устарела', 'заблокирована'))
);

CREATE TABLE IF NOT EXISTS ref.языки (
    идентификатор_языка  BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    код_языка            VARCHAR(10)  UNIQUE NOT NULL,
    название_языка       VARCHAR(100) NOT NULL
);

-- ============================================================
-- Основные таблицы схемы app
-- ============================================================
CREATE TABLE IF NOT EXISTS app.пользователи (
    идентификатор_пользователя BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    фамилия                    VARCHAR(100) NOT NULL,
    имя                        VARCHAR(100) NOT NULL,
    отчество                   VARCHAR(100),
    телефон                    VARCHAR(20)  UNIQUE NOT NULL
);

CREATE TABLE IF NOT EXISTS app.личные_данные (
    идентификатор_пользователя BIGINT PRIMARY KEY,
    дата_рождения              DATE         NOT NULL,
    email                      VARCHAR(150) UNIQUE,
    паспортные_данные          BYTEA        NOT NULL,
    CONSTRAINT личные_данные_пользователь_fk
        FOREIGN KEY (идентификатор_пользователя)
        REFERENCES app.пользователи(идентификатор_пользователя)
        ON DELETE CASCADE
);

CREATE TABLE IF NOT EXISTS app.мобильные_устройства (
    идентификатор_устройства     BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    идентификатор_пользователя   BIGINT NOT NULL,
    идентификатор_типа_устройства BIGINT NOT NULL,
    уникальный_код_устройства    BYTEA  UNIQUE NOT NULL,
    дата_привязки                TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    статус_синхронизации         VARCHAR(20) NOT NULL DEFAULT 'активен'
        CHECK (статус_синхронизации IN ('активен', 'ожидает', 'ошибка')),
    CONSTRAINT устройства_пользователь_fk
        FOREIGN KEY (идентификатор_пользователя)
        REFERENCES app.пользователи(идентификатор_пользователя)
        ON DELETE CASCADE,
    CONSTRAINT устройства_тип_fk
        FOREIGN KEY (идентификатор_типа_устройства)
        REFERENCES ref.типы_устройств(идентификатор_типа)
);

CREATE TABLE IF NOT EXISTS app.сессии_приложения (
    идентификатор_сессии   BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    идентификатор_пользователя BIGINT NOT NULL,
    идентификатор_устройства   BIGINT NOT NULL,
    время_начала           TIMESTAMPTZ NOT NULL,
    время_окончания        TIMESTAMPTZ NOT NULL
        CHECK (время_окончания > время_начала),
    ip_адрес               INET,
    CONSTRAINT сессии_пользователь_fk
        FOREIGN KEY (идентификатор_пользователя)
        REFERENCES app.пользователи(идентификатор_пользователя)
        ON DELETE CASCADE,
    CONSTRAINT сессии_устройство_fk
        FOREIGN KEY (идентификатор_устройства)
        REFERENCES app.мобильные_устройства(идентификатор_устройства)
        ON DELETE CASCADE
);

CREATE TABLE IF NOT EXISTS app.настройки_приложения (
    идентификатор_настройки  BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    идентификатор_пользователя BIGINT NOT NULL,
    ключ_настройки           VARCHAR(100) NOT NULL,
    значение_настройки       VARCHAR(500) NOT NULL,
    дата_изменения           TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT настройки_пользователь_fk
        FOREIGN KEY (идентификатор_пользователя)
        REFERENCES app.пользователи(идентификатор_пользователя)
        ON DELETE CASCADE
);

CREATE TABLE IF NOT EXISTS app.отзывы (
    идентификатор_отзыва     BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    идентификатор_пользователя BIGINT NOT NULL,
    идентификатор_версии     BIGINT,
    оценка                   INTEGER NOT NULL CHECK (оценка BETWEEN 1 AND 5),
    текст_отзыва             VARCHAR(200),
    дата_отзыва              TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT отзывы_пользователь_fk
        FOREIGN KEY (идентификатор_пользователя)
        REFERENCES app.пользователи(идентификатор_пользователя)
        ON DELETE CASCADE,
    CONSTRAINT отзывы_версия_fk
        FOREIGN KEY (идентификатор_версии)
        REFERENCES ref.версии_приложения(идентификатор_версии)
);

-- ============================================================
-- Таблицы схемы audit
-- ============================================================
CREATE TABLE IF NOT EXISTS audit.журнал_входов (
    идентификатор_входа    BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    время_подключения      TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    имя_пользователя       VARCHAR(20)  NOT NULL,
    ip_адрес_клиента       INET,
    информация_об_устройстве VARCHAR(150)
);

CREATE TABLE IF NOT EXISTS audit.журнал_изменений (
    идентификатор_изменения BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    время_изменения        TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    имя_пользователя       VARCHAR(20)  NOT NULL,
    схема_таблицы          TEXT         NOT NULL,
    имя_таблицы            TEXT         NOT NULL,
    тип_операции           VARCHAR(10)  NOT NULL
        CHECK (тип_операции IN ('INSERT', 'UPDATE', 'DELETE')),
    идентификатор_строки   TEXT,
    старые_данные          JSONB,
    новые_данные           JSONB
);

-- ============================================================
-- Таблица схемы stg
-- ============================================================
CREATE TABLE IF NOT EXISTS stg.буфер_синхронизации (
    идентификатор_буфера    BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    уникальный_код_устройства BYTEA NOT NULL,
    сырые_данные            JSONB NOT NULL,
    время_получения         TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    статус_обработки        VARCHAR(20) NOT NULL DEFAULT 'ожидает'
        CHECK (статус_обработки IN ('ожидает', 'обработан', 'ошибка'))
);

-- ============================================================
-- Индексы
-- ============================================================
CREATE INDEX IF NOT EXISTS idx_устройства_пользователь
    ON app.мобильные_устройства (идентификатор_пользователя);
CREATE INDEX IF NOT EXISTS idx_сессии_пользователь
    ON app.сессии_приложения (идентификатор_пользователя);
CREATE INDEX IF NOT EXISTS idx_сессии_устройство
    ON app.сессии_приложения (идентификатор_устройства);
CREATE INDEX IF NOT EXISTS idx_настройки_пользователь
    ON app.настройки_приложения (идентификатор_пользователя);
CREATE INDEX IF NOT EXISTS idx_отзывы_пользователь
    ON app.отзывы (идентификатор_пользователя);

-- ============================================================
-- Тестовые данные
-- ============================================================
INSERT INTO ref.типы_устройств (код_типа, название_типа, производитель) VALUES
('iphone', 'iPhone', 'Apple'),
('android', 'Android', 'Google'),
('huawei', 'Huawei', 'Huawei');

INSERT INTO ref.версии_приложения (номер_версии, дата_выпуска, статус_поддержки) VALUES
('1.0.0', '2025-01-01', 'устарела'),
('2.0.0', '2025-06-01', 'активна'),
('2.1.0', '2026-01-01', 'активна');

INSERT INTO ref.языки (код_языка, название_языка) VALUES
('ru', 'Русский'),
('en', 'English'),
('de', 'Deutsch');

INSERT INTO app.пользователи (фамилия, имя, отчество, телефон) VALUES
('Иванов', 'Иван', 'Иванович', '+79001111111'),
('Петров', 'Петр', 'Петрович', '+79002222222'),
('Сидоров', 'Сидор', 'Сидорович', '+79003333333'),
('Смирнова', 'Анна', 'Алексеевна', '+79004444444'),
('Кузнецов', 'Дмитрий', 'Олегович', '+79005555555');

INSERT INTO app.личные_данные (идентификатор_пользователя, дата_рождения, email, паспортные_данные) VALUES
(1, '1990-05-15', 'ivanov@mail.ru', E'\\x31323334'),
(2, '1985-11-20', 'petrov@mail.ru', E'\\x35363738'),
(3, '1995-03-10', 'sidorov@mail.ru', E'\\x39303132');

INSERT INTO app.мобильные_устройства
    (идентификатор_пользователя, идентификатор_типа_устройства, уникальный_код_устройства) VALUES
(1, 1, decode('a1b2c3d4', 'hex')),
(2, 2, decode('e5f6a7b8', 'hex')),
(3, 3, decode('c9d0e1f2', 'hex'));

INSERT INTO app.сессии_приложения
    (идентификатор_пользователя, идентификатор_устройства, время_начала, время_окончания, ip_адрес) VALUES
(1, 1, '2026-12-18 10:00:00+03', '2026-12-18 10:30:00+03', '192.168.1.1'),
(2, 2, '2026-12-18 11:00:00+03', '2026-12-18 11:45:00+03', '192.168.1.2'),
(3, 3, '2026-12-18 12:00:00+03', '2026-12-18 12:20:00+03', '192.168.1.3');

INSERT INTO app.настройки_приложения (идентификатор_пользователя, ключ_настройки, значение_настройки) VALUES
(1, 'theme', 'dark'),
(2, 'theme', 'light'),
(3, 'language', 'ru');

INSERT INTO app.отзывы (идентификатор_пользователя, идентификатор_версии, оценка, текст_отзыва) VALUES
(1, 3, 5, 'Отличное приложение'),
(2, 3, 4, 'Хорошо, но есть баги'),
(3, 2, 3, 'Нормально');

INSERT INTO stg.буфер_синхронизации (уникальный_код_устройства, сырые_данные) VALUES
(decode('a1b2c3d4', 'hex'), '{"sync": "data1"}'),
(decode('e5f6a7b8', 'hex'), '{"sync": "data2"}');

-- ============================================================
-- Создание ролей
-- ============================================================
CREATE ROLE app_reader  NOLOGIN;
CREATE ROLE app_writer  NOLOGIN;
CREATE ROLE app_owner   NOLOGIN;
CREATE ROLE auditor     NOLOGIN;
CREATE ROLE ddl_admin   NOLOGIN;
CREATE ROLE dml_admin   NOLOGIN;
CREATE ROLE security_admin NOLOGIN;

CREATE ROLE user_reader LOGIN PASSWORD 'reader_pass' NOINHERIT;
CREATE ROLE user_writer LOGIN PASSWORD 'writer_pass' NOINHERIT;

GRANT app_reader  TO user_reader;
GRANT app_writer  TO user_writer;

-- ============================================================
-- Сброс прав PUBLIC и DEFAULT PRIVILEGES
-- ============================================================
REVOKE ALL ON DATABASE current_database() FROM PUBLIC;
REVOKE ALL ON SCHEMA app, ref, audit, stg FROM PUBLIC;
REVOKE ALL ON ALL TABLES IN SCHEMA app, ref, audit, stg FROM PUBLIC;
REVOKE ALL ON ALL FUNCTIONS IN SCHEMA app, ref, audit, stg FROM PUBLIC;

ALTER DEFAULT PRIVILEGES IN SCHEMA app  REVOKE ALL ON TABLES FROM PUBLIC;
ALTER DEFAULT PRIVILEGES IN SCHEMA ref  REVOKE ALL ON TABLES FROM PUBLIC;
ALTER DEFAULT PRIVILEGES IN SCHEMA audit REVOKE ALL ON TABLES FROM PUBLIC;
ALTER DEFAULT PRIVILEGES IN SCHEMA stg  REVOKE ALL ON TABLES FROM PUBLIC;
ALTER DEFAULT PRIVILEGES IN SCHEMA app  REVOKE ALL ON FUNCTIONS FROM PUBLIC;
ALTER DEFAULT PRIVILEGES IN SCHEMA ref  REVOKE ALL ON FUNCTIONS FROM PUBLIC;
ALTER DEFAULT PRIVILEGES IN SCHEMA audit REVOKE ALL ON FUNCTIONS FROM PUBLIC;
ALTER DEFAULT PRIVILEGES IN SCHEMA stg  REVOKE ALL ON FUNCTIONS FROM PUBLIC;

-- ============================================================
-- Выдача прав ролям
-- ============================================================
GRANT USAGE ON SCHEMA app, ref, stg TO app_reader, app_writer, app_owner, dml_admin;
GRANT USAGE ON SCHEMA audit TO auditor;

GRANT SELECT ON ALL TABLES IN SCHEMA ref, app TO app_reader;
GRANT INSERT ON stg.буфер_синхронизации TO app_reader;

GRANT SELECT, INSERT, UPDATE ON ALL TABLES IN SCHEMA app, stg TO app_writer;
GRANT SELECT ON ALL TABLES IN SCHEMA ref TO app_writer;
GRANT USAGE, SELECT ON ALL SEQUENCES IN SCHEMA app, stg TO app_writer;

GRANT ALL ON ALL TABLES IN SCHEMA app TO app_owner;
GRANT ALL ON ALL TABLES IN SCHEMA ref TO app_owner;
GRANT ALL ON ALL TABLES IN SCHEMA stg TO app_owner;
GRANT ALL ON ALL SEQUENCES IN SCHEMA app, ref, stg TO app_owner;

GRANT SELECT ON ALL TABLES IN SCHEMA audit TO auditor;
GRANT USAGE, SELECT ON ALL SEQUENCES IN SCHEMA audit TO auditor;

GRANT SELECT, INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA ref, app, stg TO dml_admin;
GRANT USAGE, SELECT ON ALL SEQUENCES IN SCHEMA ref, app, stg TO dml_admin;

GRANT CREATE ON SCHEMA app, ref, audit, stg TO ddl_admin;

-- ============================================================
-- Сегменты и доступ ролей
-- ============================================================
CREATE TABLE IF NOT EXISTS ref.сегменты (
    идентификатор_сегмента INTEGER PRIMARY KEY,
    код                    VARCHAR(30) UNIQUE NOT NULL,
    название               VARCHAR(100) NOT NULL,
    активен                BOOLEAN NOT NULL DEFAULT TRUE
);

INSERT INTO ref.сегменты (идентификатор_сегмента, код, название) VALUES
(1, 'main', 'Головной офис'),
(2, 'branch_north', 'Северный филиал'),
(3, 'branch_south', 'Южный филиал');

CREATE TABLE IF NOT EXISTS ref.доступ_ролей (
    имя_роли               VARCHAR(64) NOT NULL,
    идентификатор_сегмента INTEGER NOT NULL,
    PRIMARY KEY (имя_роли, идентификатор_сегмента),
    CONSTRAINT доступ_ролей_сегмент_fk
        FOREIGN KEY (идентификатор_сегмента)
        REFERENCES ref.сегменты(идентификатор_сегмента)
);

INSERT INTO ref.доступ_ролей (имя_роли, идентификатор_сегмента) VALUES
('app_reader', 1), ('app_reader', 2), ('app_reader', 3),
('app_writer', 1), ('app_writer', 2), ('app_writer', 3),
('app_owner',  1), ('app_owner',  2), ('app_owner',  3),
('dml_admin',  1), ('dml_admin',  2), ('dml_admin',  3),
('auditor',    1), ('auditor',    2), ('auditor',    3);

-- ============================================================
-- Добавление идентификатора сегмента и включение RLS
-- ============================================================
ALTER TABLE app.пользователи
    ADD COLUMN идентификатор_сегмента INTEGER NOT NULL DEFAULT 1;
ALTER TABLE app.мобильные_устройства
    ADD COLUMN идентификатор_сегмента INTEGER NOT NULL DEFAULT 1;
ALTER TABLE app.сессии_приложения
    ADD COLUMN идентификатор_сегмента INTEGER NOT NULL DEFAULT 1;
ALTER TABLE app.настройки_приложения
    ADD COLUMN идентификатор_сегмента INTEGER NOT NULL DEFAULT 1;
ALTER TABLE app.отзывы
    ADD COLUMN идентификатор_сегмента INTEGER NOT NULL DEFAULT 1;

ALTER TABLE app.пользователи
    ADD CONSTRAINT пользователи_сегмент_fk
    FOREIGN KEY (идентификатор_сегмента) REFERENCES ref.сегменты(идентификатор_сегмента);
ALTER TABLE app.мобильные_устройства
    ADD CONSTRAINT устройства_сегмент_fk
    FOREIGN KEY (идентификатор_сегмента) REFERENCES ref.сегменты(идентификатор_сегмента);
ALTER TABLE app.сессии_приложения
    ADD CONSTRAINT сессии_сегмент_fk
    FOREIGN KEY (идентификатор_сегмента) REFERENCES ref.сегменты(идентификатор_сегмента);
ALTER TABLE app.настройки_приложения
    ADD CONSTRAINT настройки_сегмент_fk
    FOREIGN KEY (идентификатор_сегмента) REFERENCES ref.сегменты(идентификатор_сегмента);
ALTER TABLE app.отзывы
    ADD CONSTRAINT отзывы_сегмент_fk
    FOREIGN KEY (идентификатор_сегмента) REFERENCES ref.сегменты(идентификатор_сегмента);

CREATE INDEX IF NOT EXISTS idx_пользователи_сегмент ON app.пользователи (идентификатор_сегмента);
CREATE INDEX IF NOT EXISTS idx_устройства_сегмент   ON app.мобильные_устройства (идентификатор_сегмента);
CREATE INDEX IF NOT EXISTS idx_сессии_сегмент       ON app.сессии_приложения (идентификатор_сегмента);
CREATE INDEX IF NOT EXISTS idx_настройки_сегмент    ON app.настройки_приложения (идентификатор_сегмента);
CREATE INDEX IF NOT EXISTS idx_отзывы_сегмент       ON app.отзывы (идентификатор_сегмента);

ALTER TABLE app.пользователи          ENABLE ROW LEVEL SECURITY;
ALTER TABLE app.пользователи          FORCE ROW LEVEL SECURITY;
ALTER TABLE app.мобильные_устройства  ENABLE ROW LEVEL SECURITY;
ALTER TABLE app.мобильные_устройства  FORCE ROW LEVEL SECURITY;
ALTER TABLE app.сессии_приложения     ENABLE ROW LEVEL SECURITY;
ALTER TABLE app.сессии_приложения     FORCE ROW LEVEL SECURITY;
ALTER TABLE app.настройки_приложения  ENABLE ROW LEVEL SECURITY;
ALTER TABLE app.настройки_приложения  FORCE ROW LEVEL SECURITY;
ALTER TABLE app.отзывы                ENABLE ROW LEVEL SECURITY;
ALTER TABLE app.отзывы                FORCE ROW LEVEL SECURITY;

-- ============================================================
-- Политики RLS
-- ============================================================
CREATE POLICY pol_select ON app.пользователи FOR SELECT
    USING (
        идентификатор_сегмента = NULLIF(current_setting('app.segment_id', true), '')::INTEGER
        OR EXISTS (SELECT 1 FROM ref.доступ_ролей
                   WHERE имя_роли = current_user
                     AND идентификатор_сегмента = app.пользователи.идентификатор_сегмента)
        OR current_user = 'auditor'
    );

CREATE POLICY pol_insert ON app.пользователи FOR INSERT
    WITH CHECK (
        идентификатор_сегмента = NULLIF(current_setting('app.segment_id', true), '')::INTEGER
        OR EXISTS (SELECT 1 FROM ref.доступ_ролей
                   WHERE имя_роли = current_user
                     AND идентификатор_сегмента = app.пользователи.идентификатор_сегмента)
        OR current_user = 'auditor'
    );

CREATE POLICY pol_update ON app.пользователи FOR UPDATE
    USING (
        идентификатор_сегмента = NULLIF(current_setting('app.segment_id', true), '')::INTEGER
        OR EXISTS (SELECT 1 FROM ref.доступ_ролей
                   WHERE имя_роли = current_user
                     AND идентификатор_сегмента = app.пользователи.идентификатор_сегмента)
        OR current_user = 'auditor'
    )
    WITH CHECK (
        идентификатор_сегмента = NULLIF(current_setting('app.segment_id', true), '')::INTEGER
        OR EXISTS (SELECT 1 FROM ref.доступ_ролей
                   WHERE имя_роли = current_user
                     AND идентификатор_сегмента = app.пользователи.идентификатор_сегмента)
        OR current_user = 'auditor'
    );

CREATE POLICY pol_delete ON app.пользователи FOR DELETE
    USING (
        идентификатор_сегмента = NULLIF(current_setting('app.segment_id', true), '')::INTEGER
        OR EXISTS (SELECT 1 FROM ref.доступ_ролей
                   WHERE имя_роли = current_user
                     AND идентификатор_сегмента = app.пользователи.идентификатор_сегмента)
        OR current_user = 'auditor'
    );

-- Аналогичные политики SELECT/INSERT/UPDATE/DELETE для остальных таблиц app
-- (app.мобильные_устройства, app.сессии_приложения,
--  app.настройки_приложения, app.отзывы) — идентичный шаблон
-- с заменой имени таблицы.

-- ============================================================
-- Функция передачи контекста
-- ============================================================
CREATE OR REPLACE FUNCTION app.set_session_ctx(
    p_segment_id INTEGER,
    p_actor_id   VARCHAR(64)
)
RETURNS VOID
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = app, ref, pg_catalog, pg_temp
AS $$
DECLARE
    v_active BOOLEAN;
BEGIN
    IF p_segment_id IS NULL OR p_actor_id IS NULL THEN
        RAISE EXCEPTION 'Параметры segment_id и actor_id обязательны';
    END IF;

    SELECT активен INTO v_active
    FROM ref.сегменты
    WHERE идентификатор_сегмента = p_segment_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Сегмент с id=% не найден', p_segment_id;
    END IF;

    IF NOT v_active THEN
        RAISE EXCEPTION 'Сегмент с id=% неактивен', p_segment_id;
    END IF;

    IF NOT EXISTS (
        SELECT 1 FROM ref.доступ_ролей
        WHERE имя_роли = p_actor_id
          AND идентификатор_сегмента = p_segment_id
    ) THEN
        RAISE EXCEPTION 'Роль % не имеет доступа к сегменту с id=%',
            p_actor_id, p_segment_id;
    END IF;

    PERFORM set_config('app.segment_id', p_segment_id::TEXT, FALSE);
END;
$$;

ALTER FUNCTION app.set_session_ctx(INTEGER, VARCHAR) OWNER TO postgres;
REVOKE ALL ON FUNCTION app.set_session_ctx(INTEGER, VARCHAR) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION app.set_session_ctx(INTEGER, VARCHAR)
    TO app_reader, app_writer, app_owner, dml_admin;

-- ============================================================
-- Логирование подключений
-- ============================================================
CREATE TABLE IF NOT EXISTS stg.вход_в_систему (
    идентификатор_входа BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    время_входа         TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp(),
    имя_роли            VARCHAR(64) NOT NULL DEFAULT current_user,
    ip_адрес            INET DEFAULT inet_client_addr(),
    приложение          VARCHAR(150) DEFAULT current_setting('application_name', true)
);

CREATE OR REPLACE FUNCTION audit.trg_log_login()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = audit, pg_catalog, pg_temp
AS $$
BEGIN
    INSERT INTO audit.журнал_входов (
        имя_пользователя,
        ip_адрес_клиента,
        информация_об_устройстве
    ) VALUES (
        NEW.имя_роли,
        NEW.ip_адрес,
        NEW.приложение
    );
    RETURN NEW;
END;
$$;

ALTER FUNCTION audit.trg_log_login() OWNER TO postgres;
REVOKE ALL ON FUNCTION audit.trg_log_login() FROM PUBLIC;

CREATE TRIGGER trg_log_login
AFTER INSERT ON stg.вход_в_систему
FOR EACH ROW
EXECUTE FUNCTION audit.trg_log_login();

REVOKE ALL ON stg.вход_в_систему FROM PUBLIC;
GRANT USAGE ON SCHEMA stg TO app_reader, app_writer, app_owner, auditor, dml_admin;
GRANT INSERT, SELECT ON stg.вход_в_систему TO app_reader, app_writer, app_owner, auditor, dml_admin;

-- ============================================================
-- Функции SECURITY DEFINER для чувствительных операций
-- ============================================================
CREATE TABLE IF NOT EXISTS audit.журнал_вызовов_функций (
    идентификатор_записи BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    время_вызова         TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    имя_функции          VARCHAR(100) NOT NULL,
    роль_вызвавшего      VARCHAR(63)  NOT NULL,
    входные_параметры    JSONB,
    успешно              BOOLEAN      NOT NULL DEFAULT TRUE,
    сообщение_об_ошибке  TEXT
);

REVOKE ALL ON audit.журнал_вызовов_функций FROM PUBLIC;
GRANT SELECT ON audit.журнал_вызовов_функций TO auditor;

CREATE OR REPLACE FUNCTION app.зарегистрировать_устройство(
    p_уникальный_код         BYTEA,
    p_id_пользователя        BIGINT,
    p_id_типа_устройства     BIGINT
)
RETURNS BIGINT
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = app, ref, audit, pg_catalog, pg_temp
AS $$
DECLARE
    v_device_id BIGINT;
BEGIN
    IF p_уникальный_код IS NULL OR octet_length(p_уникальный_код) < 4 THEN
        RAISE EXCEPTION 'Уникальный код должен быть не менее 4 байт';
    END IF;

    IF NOT EXISTS (SELECT 1 FROM app.пользователи
                   WHERE идентификатор_пользователя = p_id_пользователя) THEN
        RAISE EXCEPTION 'Пользователь с id=% не найден', p_id_пользователя;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM ref.типы_устройств
                   WHERE идентификатор_типа = p_id_типа_устройства) THEN
        RAISE EXCEPTION 'Тип устройства с id=% не найден', p_id_типа_устройства;
    END IF;

    IF EXISTS (SELECT 1 FROM app.мобильные_устройства
               WHERE уникальный_код_устройства = p_уникальный_код) THEN
        RAISE EXCEPTION 'Устройство с таким уникальным кодом уже зарегистрировано';
    END IF;

    INSERT INTO app.мобильные_устройства
        (идентификатор_пользователя, идентификатор_типа_устройства,
         уникальный_код_устройства, идентификатор_сегмента)
    VALUES (p_id_пользователя, p_id_типа_устройства,
            p_уникальный_код, 1)
    RETURNING идентификатор_устройства INTO v_device_id;

    INSERT INTO audit.журнал_вызовов_функций
        (имя_функции, роль_вызвавшего, входные_параметры, успешно)
    VALUES ('зарегистрировать_устройство', current_user,
            jsonb_build_object('id_пользователя', p_id_пользователя,
                               'id_типа_устройства', p_id_типа_устройства),
            TRUE);

    RETURN v_device_id;
END;
$$;

ALTER FUNCTION app.зарегистрировать_устройство(BYTEA, BIGINT, BIGINT) OWNER TO postgres;
REVOKE ALL ON FUNCTION app.зарегистрировать_устройство(BYTEA, BIGINT, BIGINT) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION app.зарегистрировать_устройство(BYTEA, BIGINT, BIGINT)
    TO app_reader, app_writer, app_owner;

CREATE OR REPLACE FUNCTION app.завершить_сессию(p_id_сессии BIGINT)
RETURNS BOOLEAN
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = app, audit, pg_catalog, pg_temp
AS $$
DECLARE
    v_closed BOOLEAN;
BEGIN
    SELECT (время_окончания IS NOT NULL) INTO v_closed
    FROM app.сессии_приложения
    WHERE идентификатор_сессии = p_id_сессии;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Сессия с id=% не найдена', p_id_сессии;
    END IF;

    IF v_closed THEN
        RAISE EXCEPTION 'Сессия уже завершена';
    END IF;

    UPDATE app.сессии_приложения
    SET время_окончания = now()
    WHERE идентификатор_сессии = p_id_сессии;

    INSERT INTO audit.журнал_вызовов_функций
        (имя_функции, роль_вызвавшего, входные_параметры, успешно)
    VALUES ('завершить_сессию', current_user,
            jsonb_build_object('id_сессии', p_id_сессии), TRUE);

    RETURN TRUE;
END;
$$;

ALTER FUNCTION app.завершить_сессию(BIGINT) OWNER TO postgres;
REVOKE ALL ON FUNCTION app.завершить_сессию(BIGINT) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION app.завершить_сессию(BIGINT)
    TO app_reader, app_writer, app_owner;

CREATE OR REPLACE FUNCTION app.обновить_настройку(
    p_id_настройки     BIGINT,
    p_id_пользователя  BIGINT,
    p_новое_значение   VARCHAR(500)
)
RETURNS VOID
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = app, audit, pg_catalog, pg_temp
AS $$
DECLARE
    v_owner BIGINT;
BEGIN
    IF p_новое_значение IS NULL OR p_новое_значение = '' THEN
        RAISE EXCEPTION 'Новое значение не может быть пустым';
    END IF;

    SELECT идентификатор_пользователя INTO v_owner
    FROM app.настройки_приложения
    WHERE идентификатор_настройки = p_id_настройки;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Настройка с id=% не найдена', p_id_настройки;
    END IF;

    IF v_owner <> p_id_пользователя THEN
        RAISE EXCEPTION 'Нет прав на изменение настройки другого пользователя';
    END IF;

    UPDATE app.настройки_приложения
    SET значение_настройки = p_новое_значение,
        дата_изменения = now()
    WHERE идентификатор_настройки = p_id_настройки;

    INSERT INTO audit.журнал_вызовов_функций
        (имя_функции, роль_вызвавшего, входные_параметры, успешно)
    VALUES ('обновить_настройку', current_user,
            jsonb_build_object('id_настройки', p_id_настройки,
                               'id_пользователя', p_id_пользователя,
                               'новое_значение', p_новое_значение),
            TRUE);
END;
$$;

ALTER FUNCTION app.обновить_настройку(BIGINT, BIGINT, VARCHAR) OWNER TO postgres;
REVOKE ALL ON FUNCTION app.обновить_настройку(BIGINT, BIGINT, VARCHAR) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION app.обновить_настройку(BIGINT, BIGINT, VARCHAR)
    TO app_reader, app_writer, app_owner;

-- ============================================================
-- История изменений (row_change_log)
-- ============================================================
CREATE TABLE IF NOT EXISTS audit.row_change_log (
    идентификатор_записи  BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    время                 TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp(),
    имя_таблицы           TEXT NOT NULL,
    тип_операции          VARCHAR(10) NOT NULL,
    вызвавшая_роль        VARCHAR(64) NOT NULL,
    логин_сеанса          VARCHAR(64) NOT NULL,
    идентификатор_сегмента INTEGER,
    идентификатор_строки  BIGINT,
    old_data              JSONB,
    new_data              JSONB
);

CREATE TABLE IF NOT EXISTS audit.row_change_log_archive (
    LIKE audit.row_change_log INCLUDING ALL,
    archived_at TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp()
);

REVOKE ALL ON audit.row_change_log, audit.row_change_log_archive FROM PUBLIC;
GRANT SELECT ON audit.row_change_log, audit.row_change_log_archive TO auditor;

CREATE OR REPLACE FUNCTION audit.log_row_change()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = audit, pg_catalog, pg_temp
AS $$
DECLARE
    v_old JSONB;
    v_new JSONB;
    v_segment INTEGER;
BEGIN
    v_old := to_jsonb(OLD);
    v_new := to_jsonb(NEW);

    IF TG_TABLE_NAME = 'отзывы' THEN
        v_old := jsonb_set(v_old, '{идентификатор_пользователя}', '"[СКРЫТО]"');
        v_new := jsonb_set(v_new, '{идентификатор_пользователя}', '"[СКРЫТО]"');
    ELSIF TG_TABLE_NAME = 'настройки_приложения' THEN
        v_old := jsonb_set(v_old, '{значение_настройки}', '"[СКРЫТО]"');
        v_new := jsonb_set(v_new, '{значение_настройки}', '"[СКРЫТО]"');
    END IF;

    IF TG_OP = 'DELETE' THEN
        v_new := NULL;
        v_segment := OLD.идентификатор_сегмента;
    ELSIF TG_OP = 'UPDATE' THEN
        v_segment := NEW.идентификатор_сегмента;
    ELSE
        v_segment := NEW.идентификатор_сегмента;
    END IF;

    INSERT INTO audit.row_change_log
        (имя_таблицы, тип_операции, вызвавшая_роль, логин_сеанса,
         идентификатор_сегмента, идентификатор_строки, old_data, new_data)
    VALUES (
        TG_TABLE_NAME, TG_OP, current_user, session_user,
        v_segment,
        COALESCE(NEW.идентификатор_отзыва, NEW.идентификатор_настройки,
                 OLD.идентификатор_отзыва, OLD.идентификатор_настройки),
        v_old, v_new
    );

    RETURN COALESCE(NEW, OLD);
END;
$$;

ALTER FUNCTION audit.log_row_change() OWNER TO postgres;

CREATE TRIGGER trg_отзывы_log
AFTER UPDATE OR DELETE ON app.отзывы
FOR EACH ROW EXECUTE FUNCTION audit.log_row_change();

CREATE TRIGGER trg_настройки_log
AFTER UPDATE OR DELETE ON app.настройки_приложения
FOR EACH ROW EXECUTE FUNCTION audit.log_row_change();

-- ============================================================
-- Архивирование журнала
-- ============================================================
CREATE OR REPLACE FUNCTION audit.backup_audit_logs(p_days_interval INT)
RETURNS TABLE (archived_count BIGINT, deleted_count BIGINT)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = audit, pg_catalog, pg_temp
AS $$
DECLARE
    v_boundary TIMESTAMPTZ;
BEGIN
    IF p_days_interval IS NULL OR p_days_interval < 1 THEN
        RAISE EXCEPTION 'Интервал должен быть не меньше 1 дня';
    END IF;

    v_boundary := clock_timestamp() - make_interval(days => p_days_interval);

    INSERT INTO audit.row_change_log_archive
        (время, имя_таблицы, тип_операции, вызвавшая_роль,
         логин_сеанса, идентификатор_сегмента, идентификатор_строки,
         old_data, new_data)
    SELECT время, имя_таблицы, тип_операции, вызвавшая_роль,
           логин_сеанса, идентификатор_сегмента, идентификатор_строки,
           old_data, new_data
    FROM audit.row_change_log
    WHERE время < v_boundary;

    GET DIAGNOSTICS archived_count = ROW_COUNT;

    DELETE FROM audit.row_change_log WHERE время < v_boundary;

    GET DIAGNOSTICS deleted_count = ROW_COUNT;

    RETURN NEXT;
END;
$$;

ALTER FUNCTION audit.backup_audit_logs(INT) OWNER TO postgres;
REVOKE ALL ON FUNCTION audit.backup_audit_logs(INT) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION audit.backup_audit_logs(INT) TO auditor;

-- ============================================================
-- Система временных привилегий (JIT Access)
-- ============================================================
CREATE TABLE IF NOT EXISTS audit.temp_access_log (
    request_id    BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    request_time  TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp(),
    caller_role   VARCHAR(64) NOT NULL,
    operation     VARCHAR(100) NOT NULL,
    expires_at    TIMESTAMPTZ NOT NULL
);

CREATE INDEX IF NOT EXISTS idx_temp_access_log_role_op
    ON audit.temp_access_log (caller_role, operation, expires_at);

REVOKE ALL ON audit.temp_access_log FROM PUBLIC;
GRANT SELECT ON audit.temp_access_log TO auditor;

CREATE OR REPLACE FUNCTION app.request_temp_privilege(
    p_operation_name TEXT,
    p_duration_min   INT
)
RETURNS TIMESTAMPTZ
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = audit, pg_catalog, pg_temp
AS $$
DECLARE
    v_caller  TEXT;
    v_expires TIMESTAMPTZ;
BEGIN
    v_caller := COALESCE(
        NULLIF(NULLIF(current_setting('role', true), ''), 'none'),
        session_user::TEXT
    );

    IF v_caller <> 'app_writer'
       OR p_operation_name IS DISTINCT FROM 'удалить_пользователя'
    THEN
        RAISE EXCEPTION 'Операция % не разрешена роли %',
            p_operation_name, v_caller;
    END IF;

    IF p_duration_min IS NULL OR p_duration_min < 1 THEN
        RAISE EXCEPTION 'duration_min должен быть не меньше 1';
    END IF;

    v_expires := clock_timestamp() + make_interval(mins => p_duration_min);

    INSERT INTO audit.temp_access_log (caller_role, operation, expires_at)
    VALUES (v_caller, p_operation_name, v_expires);

    PERFORM set_config('app.temp_privilege_until', v_expires::TEXT, FALSE);

    RETURN v_expires;
END;
$$;

ALTER FUNCTION app.request_temp_privilege(TEXT, INT) OWNER TO postgres;
REVOKE ALL ON FUNCTION app.request_temp_privilege(TEXT, INT) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION app.request_temp_privilege(TEXT, INT) TO app_writer;

DO $$ BEGIN
    IF NOT EXISTS (SELECT FROM pg_roles WHERE rolname='jit_owner') THEN
        CREATE ROLE jit_owner WITH BYPASSRLS NOLOGIN;
    END IF;
END $$;

GRANT USAGE ON SCHEMA app, ref, audit TO jit_owner;
GRANT ALL ON ALL TABLES IN SCHEMA app TO jit_owner;
GRANT ALL ON ALL TABLES IN SCHEMA ref TO jit_owner;
GRANT ALL ON ALL TABLES IN SCHEMA audit TO jit_owner;
GRANT USAGE ON ALL SEQUENCES IN SCHEMA app TO jit_owner;

CREATE OR REPLACE FUNCTION app.удалить_пользователя(
    p_id_пользователя BIGINT
)
RETURNS BIGINT
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = app, ref, audit, pg_catalog, pg_temp
AS $$
DECLARE
    v_caller  TEXT;
    v_guc     TEXT;
    v_exp     TIMESTAMPTZ;
    v_segment INTEGER;
BEGIN
    v_caller := COALESCE(
        NULLIF(NULLIF(current_setting('role', true), ''), 'none'),
        session_user::TEXT
    );
    v_guc := NULLIF(current_setting('app.temp_privilege_until', true), '');

    SELECT l.expires_at INTO v_exp
    FROM audit.temp_access_log l
    WHERE l.caller_role = v_caller
      AND l.operation = 'удалить_пользователя'
    ORDER BY l.request_id DESC
    LIMIT 1;

    IF v_exp IS NULL
       OR v_guc IS NULL
       OR v_exp <= clock_timestamp()
       OR v_guc::TIMESTAMPTZ <= clock_timestamp()
    THEN
        RAISE EXCEPTION 'Временная привилегия удалить_пользователя не активна или истекла';
    END IF;

    SELECT идентификатор_сегмента INTO v_segment
    FROM app.пользователи
    WHERE идентификатор_пользователя = p_id_пользователя;

    IF v_segment IS NULL THEN
        RAISE EXCEPTION 'Пользователь с id=% не найден', p_id_пользователя;
    END IF;

    IF NOT EXISTS (
        SELECT 1 FROM ref.доступ_ролей
        WHERE имя_роли = v_caller
          AND идентификатор_сегмента = v_segment
    ) THEN
        RAISE EXCEPTION 'Пользователь % недоступен роли % (чужой сегмент)',
            p_id_пользователя, v_caller;
    END IF;

    DELETE FROM app.сессии_приложения
     WHERE идентификатор_пользователя = p_id_пользователя
        OR идентификатор_устройства IN (
            SELECT идентификатор_устройства
            FROM app.мобильные_устройства
            WHERE идентификатор_пользователя = p_id_пользователя
        );
    DELETE FROM app.настройки_приложения WHERE идентификатор_пользователя = p_id_пользователя;
    DELETE FROM app.отзывы               WHERE идентификатор_пользователя = p_id_пользователя;
    DELETE FROM app.мобильные_устройства WHERE идентификатор_пользователя = p_id_пользователя;
    DELETE FROM app.личные_данные        WHERE идентификатор_пользователя = p_id_пользователя;
    DELETE FROM app.пользователи         WHERE идентификатор_пользователя = p_id_пользователя;

    RETURN p_id_пользователя;
END;
$$;

ALTER FUNCTION app.удалить_пользователя(BIGINT) OWNER TO jit_owner;
REVOKE ALL ON FUNCTION app.удалить_пользователя(BIGINT) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION app.удалить_пользователя(BIGINT) TO app_writer;

-- ============================================================
-- CHECK-ограничение на сессии
-- ============================================================
ALTER TABLE app.сессии_приложения
ADD CONSTRAINT chk_сессия_корректна
CHECK (
    время_начала <= clock_timestamp()
    AND время_окончания > время_начала
    AND (время_окончания - время_начала) <= interval '24 hours'
);

CREATE OR REPLACE FUNCTION app.trg_проверка_времени_сессии()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    IF NEW.время_начала > clock_timestamp() THEN
        RAISE EXCEPTION 'Время начала сессии не может быть в будущем. Передано: %',
            NEW.время_начала;
    END IF;

    IF NEW.время_окончания <= NEW.время_начала THEN
        RAISE EXCEPTION 'Время окончания должно быть позже времени начала';
    END IF;

    IF (NEW.время_окончания - NEW.время_начала) > interval '24 hours' THEN
        RAISE EXCEPTION 'Длительность сессии (%) превышает максимально допустимую (24 часа)',
            (NEW.время_окончания - NEW.время_начала);
    END IF;

    RETURN NEW;
END;
$$;

ALTER FUNCTION app.trg_проверка_времени_сессии() OWNER TO postgres;

CREATE TRIGGER trg_проверка_времени_сессии
BEFORE INSERT OR UPDATE ON app.сессии_приложения
FOR EACH ROW
EXECUTE FUNCTION app.trg_проверка_времени_сессии();

-- ============================================================
-- Безопасные представления
-- ============================================================
CREATE OR REPLACE VIEW app.vw_отзывы_рабочее
WITH (security_invoker = true)
AS
SELECT идентификатор_отзыва,
       идентификатор_пользователя,
       идентификатор_версии,
       оценка,
       текст_отзыва,
       дата_отзыва,
       идентификатор_сегмента
FROM app.отзывы
WITH CASCADED CHECK OPTION;

CREATE OR REPLACE VIEW app.vw_отчёт_по_отзывам
WITH (security_barrier = true)
AS
SELECT идентификатор_сегмента,
       COUNT(*)           AS количество_отзывов,
       ROUND(AVG(оценка), 2) AS средняя_оценка
FROM app.отзывы
GROUP BY идентификатор_сегмента;

-- ============================================================
-- Анализ производительности
-- ============================================================
CREATE TABLE IF NOT EXISTS app.lr4_review_perf (
    идентификатор_отзыва     BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    идентификатор_пользователя BIGINT NOT NULL,
    оценка                   INTEGER NOT NULL CHECK (оценка BETWEEN 1 AND 5),
    дата_отзыва              TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp(),
    идентификатор_сегмента   INTEGER NOT NULL
);

INSERT INTO app.lr4_review_perf
    (идентификатор_пользователя, оценка, идентификатор_сегмента)
SELECT
    (random() * 1000)::INT + 1,
    (random() * 4)::INT + 1,
    CASE WHEN (random() * 100)::INT < 5 THEN 1 ELSE 2 END
FROM generate_series(1, 100000);

CREATE INDEX IF NOT EXISTS idx_perf_segment_rating_date
ON app.lr4_review_perf (идентификатор_сегмента, оценка, дата_отзыва DESC)
INCLUDE (идентификатор_отзыва);

EXPLAIN (ANALYZE, BUFFERS)
SELECT COUNT(*)
FROM app.lr4_review_perf
WHERE идентификатор_сегмента = 1 AND оценка = 1;

EXPLAIN (ANALYZE, BUFFERS)
SELECT *
FROM app.lr4_review_perf
WHERE идентификатор_сегмента = 1
ORDER BY дата_отзыва DESC
LIMIT 20;