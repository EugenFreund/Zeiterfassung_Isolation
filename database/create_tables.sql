-- =====================================================
-- PostgreSQL Schema für Zeiterfassung Admin System
-- =====================================================

-- Lösche existierende Tabellen (falls vorhanden)
DROP TABLE IF EXISTS time_entries CASCADE;
DROP TABLE IF EXISTS user_sessions CASCADE;
DROP TABLE IF EXISTS password_reset_tokens CASCADE;
DROP TABLE IF EXISTS users CASCADE;

-- =====================================================
-- USERS Tabelle - Zentrale Benutzerverwaltung
-- =====================================================
CREATE TABLE users (
    -- Primärschlüssel
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    
    -- Benutzerinformationen
    vorname VARCHAR(100) NOT NULL,
    nachname VARCHAR(100) NOT NULL,
    
    -- Authentifizierung
    password_hash VARCHAR(255) NOT NULL,
    password_reset_required BOOLEAN DEFAULT false,
    password_reset_at TIMESTAMP WITH TIME ZONE,
    
    -- Rollen und Berechtigungen
    rolle VARCHAR(20) NOT NULL DEFAULT 'user' CHECK (rolle IN ('admin', 'user')),
    
    -- Status
    is_activated BOOLEAN DEFAULT true,
    is_locked BOOLEAN DEFAULT false,
    failed_login_attempts INTEGER DEFAULT 0,
    last_failed_login TIMESTAMP WITH TIME ZONE,
    
    -- Zeitstempel
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    last_login TIMESTAMP WITH TIME ZONE,
    
    -- Constraints
    CONSTRAINT users_name_not_empty CHECK (
        LENGTH(TRIM(vorname)) > 0 AND LENGTH(TRIM(nachname)) > 0
    ),
    CONSTRAINT users_valid_role CHECK (rolle IN ('admin', 'user'))
);

-- =====================================================
-- USER_SESSIONS Tabelle - Session Management
-- =====================================================
CREATE TABLE user_sessions (
    -- Primärschlüssel
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    
    -- Benutzer-Referenz
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    
    -- Session-Daten
    session_token VARCHAR(255) NOT NULL UNIQUE,
    device_info TEXT,
    ip_address INET,
    user_agent TEXT,
    
    -- Zeitstempel
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    expires_at TIMESTAMP WITH TIME ZONE NOT NULL,
    last_activity TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    
    -- Status
    is_active BOOLEAN DEFAULT true,
    
    -- Constraints
    CONSTRAINT sessions_valid_expiry CHECK (expires_at > created_at)
);

-- =====================================================
-- PASSWORD_RESET_TOKENS Tabelle - Passwort-Reset
-- =====================================================
CREATE TABLE password_reset_tokens (
    -- Primärschlüssel
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    
    -- Benutzer-Referenz
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    
    -- Token-Daten
    token_hash VARCHAR(255) NOT NULL UNIQUE,
    
    -- Zeitstempel
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    expires_at TIMESTAMP WITH TIME ZONE NOT NULL,
    used_at TIMESTAMP WITH TIME ZONE,
    
    -- Status
    is_used BOOLEAN DEFAULT false,
    
    -- Constraints
    CONSTRAINT reset_tokens_valid_expiry CHECK (expires_at > created_at)
);

-- =====================================================
-- TIME_ENTRIES Tabelle - Zeiterfassung
-- =====================================================
CREATE TABLE time_entries (
    -- Primärschlüssel
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    
    -- Benutzer-Referenz
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    
    -- Zeiterfassung-Daten
    entry_type VARCHAR(20) NOT NULL CHECK (entry_type IN ('start', 'end', 'pause_start', 'pause_end')),
    timestamp_entry TIMESTAMP WITH TIME ZONE NOT NULL,
    
    -- Zusätzliche Informationen
    notes TEXT,
    location_info JSONB,
    device_info TEXT,
    
    -- Berechnete Felder (für Performance)
    work_date DATE GENERATED ALWAYS AS (DATE(timestamp_entry AT TIME ZONE 'Europe/Berlin')) STORED,
    
    -- Zeitstempel
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    
    -- Constraints
    CONSTRAINT time_entries_valid_type CHECK (entry_type IN ('start', 'end', 'pause_start', 'pause_end'))
);

-- =====================================================
-- INDIZES für Performance-Optimierung
-- =====================================================

-- Users Indizes
CREATE INDEX idx_users_rolle ON users(rolle);
CREATE INDEX idx_users_is_activated ON users(is_activated);
CREATE INDEX idx_users_created_at ON users(created_at);
CREATE INDEX idx_users_last_login ON users(last_login);
CREATE UNIQUE INDEX idx_users_name_unique ON users(LOWER(vorname), LOWER(nachname)) WHERE is_activated = true;

-- Sessions Indizes
CREATE INDEX idx_sessions_user_id ON user_sessions(user_id);
CREATE INDEX idx_sessions_token ON user_sessions(session_token);
CREATE INDEX idx_sessions_expires_at ON user_sessions(expires_at);
CREATE INDEX idx_sessions_is_active ON user_sessions(is_active);
CREATE INDEX idx_sessions_last_activity ON user_sessions(last_activity);

-- Password Reset Indizes
CREATE INDEX idx_reset_tokens_user_id ON password_reset_tokens(user_id);
CREATE INDEX idx_reset_tokens_expires_at ON password_reset_tokens(expires_at);
CREATE INDEX idx_reset_tokens_is_used ON password_reset_tokens(is_used);

-- Time Entries Indizes
CREATE INDEX idx_time_entries_user_id ON time_entries(user_id);
CREATE INDEX idx_time_entries_timestamp ON time_entries(timestamp_entry);
CREATE INDEX idx_time_entries_work_date ON time_entries(work_date);
CREATE INDEX idx_time_entries_entry_type ON time_entries(entry_type);
CREATE INDEX idx_time_entries_user_date ON time_entries(user_id, work_date);

-- =====================================================
-- TRIGGER für automatische Zeitstempel-Updates
-- =====================================================

-- Funktion für updated_at Trigger
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = CURRENT_TIMESTAMP;
    RETURN NEW;
END;
$$ language 'plpgsql';

-- Trigger für users Tabelle
CREATE TRIGGER update_users_updated_at 
    BEFORE UPDATE ON users 
    FOR EACH ROW 
    EXECUTE FUNCTION update_updated_at_column();

-- Trigger für time_entries Tabelle
CREATE TRIGGER update_time_entries_updated_at 
    BEFORE UPDATE ON time_entries 
    FOR EACH ROW 
    EXECUTE FUNCTION update_updated_at_column();

-- =====================================================
-- VIEWS für häufige Abfragen
-- =====================================================

-- View für aktive Benutzer mit Statistiken
CREATE VIEW active_users_stats AS
SELECT 
    u.id,
    u.vorname,
    u.nachname,
    u.rolle,
    u.is_activated,
    u.created_at,
    u.last_login,
    COUNT(te.id) as total_time_entries,
    MAX(te.timestamp_entry) as last_time_entry
FROM users u
LEFT JOIN time_entries te ON u.id = te.user_id
WHERE u.is_activated = true
GROUP BY u.id, u.vorname, u.nachname, u.rolle, u.is_activated, u.created_at, u.last_login;

-- View für tägliche Arbeitszeiten
CREATE VIEW daily_work_summary AS
SELECT 
    te.user_id,
    u.vorname,
    u.nachname,
    te.work_date,
    COUNT(CASE WHEN te.entry_type = 'start' THEN 1 END) as start_entries,
    COUNT(CASE WHEN te.entry_type = 'end' THEN 1 END) as end_entries,
    COUNT(CASE WHEN te.entry_type = 'pause_start' THEN 1 END) as pause_start_entries,
    COUNT(CASE WHEN te.entry_type = 'pause_end' THEN 1 END) as pause_end_entries,
    MIN(CASE WHEN te.entry_type = 'start' THEN te.timestamp_entry END) as first_start,
    MAX(CASE WHEN te.entry_type = 'end' THEN te.timestamp_entry END) as last_end
FROM time_entries te
JOIN users u ON te.user_id = u.id
GROUP BY te.user_id, u.vorname, u.nachname, te.work_date
ORDER BY te.work_date DESC, u.nachname, u.vorname;

-- =====================================================
-- FUNKTIONEN für Admin-Operationen
-- =====================================================

-- Funktion zum Erstellen eines neuen Benutzers
CREATE OR REPLACE FUNCTION create_user(
    p_vorname VARCHAR(100),
    p_nachname VARCHAR(100),
    p_password_hash VARCHAR(255),
    p_rolle VARCHAR(20) DEFAULT 'user'
)
RETURNS UUID AS $$
DECLARE
    new_user_id UUID;
BEGIN
    -- Validierung
    IF LENGTH(TRIM(p_vorname)) = 0 OR LENGTH(TRIM(p_nachname)) = 0 THEN
        RAISE EXCEPTION 'Vor- und Nachname dürfen nicht leer sein';
    END IF;
    
    IF p_rolle NOT IN ('admin', 'user') THEN
        RAISE EXCEPTION 'Ungültige Rolle: %', p_rolle;
    END IF;
    
    -- Benutzer erstellen
    INSERT INTO users (vorname, nachname, password_hash, rolle, password_reset_required)
    VALUES (TRIM(p_vorname), TRIM(p_nachname), p_password_hash, p_rolle, true)
    RETURNING id INTO new_user_id;
    
    RETURN new_user_id;
END;
$$ LANGUAGE plpgsql;

-- Funktion zum Zurücksetzen eines Passworts
CREATE OR REPLACE FUNCTION reset_user_password(
    p_user_id UUID,
    p_new_password_hash VARCHAR(255)
)
RETURNS BOOLEAN AS $$
BEGIN
    -- Passwort aktualisieren
    UPDATE users 
    SET 
        password_hash = p_new_password_hash,
        password_reset_required = true,
        password_reset_at = CURRENT_TIMESTAMP,
        updated_at = CURRENT_TIMESTAMP,
        failed_login_attempts = 0,
        is_locked = false
    WHERE id = p_user_id AND is_activated = true;
    
    -- Prüfen ob Update erfolgreich
    IF FOUND THEN
        -- Alle aktiven Sessions des Benutzers deaktivieren
        UPDATE user_sessions 
        SET is_active = false 
        WHERE user_id = p_user_id AND is_active = true;
        
        RETURN true;
    ELSE
        RETURN false;
    END IF;
END;
$$ LANGUAGE plpgsql;

-- Funktion zum Bereinigen abgelaufener Sessions
CREATE OR REPLACE FUNCTION cleanup_expired_sessions()
RETURNS INTEGER AS $$
DECLARE
    deleted_count INTEGER;
BEGIN
    DELETE FROM user_sessions 
    WHERE expires_at < CURRENT_TIMESTAMP OR is_active = false;
    
    GET DIAGNOSTICS deleted_count = ROW_COUNT;
    RETURN deleted_count;
END;
$$ LANGUAGE plpgsql;

-- Funktion zum Bereinigen abgelaufener Reset-Tokens
CREATE OR REPLACE FUNCTION cleanup_expired_reset_tokens()
RETURNS INTEGER AS $$
DECLARE
    deleted_count INTEGER;
BEGIN
    DELETE FROM password_reset_tokens 
    WHERE expires_at < CURRENT_TIMESTAMP OR is_used = true;
    
    GET DIAGNOSTICS deleted_count = ROW_COUNT;
    RETURN deleted_count;
END;
$$ LANGUAGE plpgsql;

-- =====================================================
-- INITIAL DATA - Standard Admin Benutzer
-- =====================================================

-- Standard Admin-Benutzer erstellen (Passwort: admin123)
-- WICHTIG: Passwort nach der ersten Anmeldung ändern!
INSERT INTO users (
    vorname, 
    nachname, 
    password_hash, 
    rolle, 
    password_reset_required,
    is_activated
) VALUES (
    'System',
    'Administrator',
    '$2b$10$rBV2HQ/qgxuMiIkDE7eeUOQVYbWdcJ2.rrmqewU5Oa6aUBJ4B4QyC', -- admin123
    'admin',
    true,
    true
) ON CONFLICT DO NOTHING;

-- =====================================================
-- KOMMENTARE und DOKUMENTATION
-- =====================================================

COMMENT ON TABLE users IS 'Zentrale Benutzerverwaltung mit Rollen und Authentifizierung';
COMMENT ON TABLE user_sessions IS 'Session-Management für angemeldete Benutzer';
COMMENT ON TABLE password_reset_tokens IS 'Tokens für Passwort-Reset-Funktionalität';
COMMENT ON TABLE time_entries IS 'Zeiterfassungseinträge der Benutzer';

COMMENT ON COLUMN users.rolle IS 'Benutzerrolle: admin oder user';
COMMENT ON COLUMN users.password_reset_required IS 'Benutzer muss Passwort bei nächster Anmeldung ändern';
COMMENT ON COLUMN users.is_locked IS 'Konto gesperrt nach zu vielen fehlgeschlagenen Anmeldeversuchen';
COMMENT ON COLUMN time_entries.entry_type IS 'Art des Eintrags: start, end, pause_start, pause_end';
COMMENT ON COLUMN time_entries.work_date IS 'Automatisch berechnetes Arbeitsdatum (Berlin Zeitzone)';

-- =====================================================
-- ERFOLGSMELDUNG
-- =====================================================

DO $$
BEGIN
    RAISE NOTICE '✅ PostgreSQL Schema erfolgreich erstellt!';
    RAISE NOTICE '📊 Tabellen: users, user_sessions, password_reset_tokens, time_entries';
    RAISE NOTICE '👤 Standard Admin: System Administrator (Passwort: admin123)';
    RAISE NOTICE '🔧 Views: active_users_stats, daily_work_summary';
    RAISE NOTICE '⚡ Funktionen: create_user, reset_user_password, cleanup_*';
    RAISE NOTICE '🚀 System ist bereit für den Einsatz!';
END $$;