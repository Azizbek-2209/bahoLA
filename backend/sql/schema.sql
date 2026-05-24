CREATE TABLE regions (
    id SERIAL PRIMARY KEY,
    name VARCHAR(180) UNIQUE NOT NULL,
    code VARCHAR(32) UNIQUE,
    created_at TIMESTAMP NOT NULL DEFAULT now(),
    updated_at TIMESTAMP NOT NULL DEFAULT now()
);

CREATE TABLE districts (
    id SERIAL PRIMARY KEY,
    name VARCHAR(180) NOT NULL,
    code VARCHAR(32),
    region_id INTEGER NOT NULL REFERENCES regions(id),
    created_at TIMESTAMP NOT NULL DEFAULT now(),
    updated_at TIMESTAMP NOT NULL DEFAULT now()
);

CREATE TABLE schools (
    id SERIAL PRIMARY KEY,
    name VARCHAR(220) NOT NULL,
    code VARCHAR(64) UNIQUE,
    logo_url VARCHAR(500),
    district_id INTEGER NOT NULL REFERENCES districts(id),
    created_at TIMESTAMP NOT NULL DEFAULT now(),
    updated_at TIMESTAMP NOT NULL DEFAULT now()
);

CREATE TABLE users (
    id SERIAL PRIMARY KEY,
    email VARCHAR(255) UNIQUE NOT NULL,
    full_name VARCHAR(220) NOT NULL,
    hashed_password VARCHAR(255) NOT NULL,
    role VARCHAR(32) NOT NULL,
    is_active BOOLEAN NOT NULL DEFAULT true,
    school_id INTEGER REFERENCES schools(id),
    created_at TIMESTAMP NOT NULL DEFAULT now(),
    updated_at TIMESTAMP NOT NULL DEFAULT now()
);

CREATE TABLE teachers (
    id SERIAL PRIMARY KEY,
    user_id INTEGER REFERENCES users(id),
    school_id INTEGER NOT NULL REFERENCES schools(id),
    employee_code VARCHAR(64) UNIQUE,
    subject VARCHAR(120),
    created_at TIMESTAMP NOT NULL DEFAULT now(),
    updated_at TIMESTAMP NOT NULL DEFAULT now()
);

CREATE TABLE classes (
    id SERIAL PRIMARY KEY,
    school_id INTEGER NOT NULL REFERENCES schools(id),
    teacher_id INTEGER REFERENCES teachers(id),
    grade INTEGER NOT NULL,
    name VARCHAR(120) NOT NULL,
    academic_year VARCHAR(32) NOT NULL DEFAULT '2026',
    created_at TIMESTAMP NOT NULL DEFAULT now(),
    updated_at TIMESTAMP NOT NULL DEFAULT now()
);

CREATE TABLE sections (
    id SERIAL PRIMARY KEY,
    class_id INTEGER NOT NULL REFERENCES classes(id),
    name VARCHAR(32) NOT NULL,
    created_at TIMESTAMP NOT NULL DEFAULT now(),
    updated_at TIMESTAMP NOT NULL DEFAULT now()
);

CREATE TABLE students (
    id SERIAL PRIMARY KEY,
    user_id INTEGER REFERENCES users(id),
    school_id INTEGER NOT NULL REFERENCES schools(id),
    class_id INTEGER NOT NULL REFERENCES classes(id),
    section_id INTEGER REFERENCES sections(id),
    roll_number VARCHAR(32) NOT NULL,
    first_name VARCHAR(120) NOT NULL,
    last_name VARCHAR(120) NOT NULL,
    guardian_phone VARCHAR(64),
    created_at TIMESTAMP NOT NULL DEFAULT now(),
    updated_at TIMESTAMP NOT NULL DEFAULT now()
);

CREATE TABLE exams (
    id SERIAL PRIMARY KEY,
    school_id INTEGER NOT NULL REFERENCES schools(id),
    teacher_id INTEGER REFERENCES teachers(id),
    class_id INTEGER REFERENCES classes(id),
    title VARCHAR(220) NOT NULL,
    subject VARCHAR(120) NOT NULL,
    topic VARCHAR(180) NOT NULL,
    grade INTEGER NOT NULL,
    difficulty VARCHAR(32) NOT NULL DEFAULT 'mixed',
    total_questions INTEGER NOT NULL DEFAULT 20,
    options_count INTEGER NOT NULL DEFAULT 4,
    duration_minutes INTEGER NOT NULL DEFAULT 45,
    status VARCHAR(32) NOT NULL DEFAULT 'draft',
    created_at TIMESTAMP NOT NULL DEFAULT now(),
    updated_at TIMESTAMP NOT NULL DEFAULT now()
);

CREATE TABLE questions (
    id SERIAL PRIMARY KEY,
    exam_id INTEGER REFERENCES exams(id),
    subject VARCHAR(120) NOT NULL,
    topic VARCHAR(180) NOT NULL,
    grade INTEGER NOT NULL,
    chapter VARCHAR(220),
    text TEXT NOT NULL,
    options JSONB NOT NULL,
    correct_option VARCHAR(8) NOT NULL,
    difficulty VARCHAR(32) NOT NULL DEFAULT 'medium',
    method VARCHAR(180),
    concept VARCHAR(180),
    estimated_solve_time_sec INTEGER NOT NULL DEFAULT 60,
    created_at TIMESTAMP NOT NULL DEFAULT now(),
    updated_at TIMESTAMP NOT NULL DEFAULT now()
);

CREATE TABLE answer_keys (
    id SERIAL PRIMARY KEY,
    exam_id INTEGER UNIQUE NOT NULL REFERENCES exams(id),
    key JSONB NOT NULL,
    created_at TIMESTAMP NOT NULL DEFAULT now(),
    updated_at TIMESTAMP NOT NULL DEFAULT now()
);

CREATE TABLE scanned_papers (
    id SERIAL PRIMARY KEY,
    exam_id INTEGER NOT NULL REFERENCES exams(id),
    student_id INTEGER REFERENCES students(id),
    image_path VARCHAR(600),
    confidence FLOAT NOT NULL DEFAULT 0,
    roll_number VARCHAR(32),
    detected_answers JSONB NOT NULL DEFAULT '{}',
    raw_marks JSONB NOT NULL DEFAULT '{}',
    offline_scan_id VARCHAR(120) UNIQUE,
    synced BOOLEAN NOT NULL DEFAULT true,
    created_at TIMESTAMP NOT NULL DEFAULT now(),
    updated_at TIMESTAMP NOT NULL DEFAULT now()
);

CREATE TABLE results (
    id SERIAL PRIMARY KEY,
    exam_id INTEGER NOT NULL REFERENCES exams(id),
    student_id INTEGER REFERENCES students(id),
    scanned_paper_id INTEGER REFERENCES scanned_papers(id),
    score FLOAT NOT NULL DEFAULT 0,
    total INTEGER NOT NULL DEFAULT 0,
    percentage FLOAT NOT NULL DEFAULT 0,
    correct_count INTEGER NOT NULL DEFAULT 0,
    wrong_count INTEGER NOT NULL DEFAULT 0,
    skipped_count INTEGER NOT NULL DEFAULT 0,
    answers JSONB NOT NULL DEFAULT '{}',
    topic_analysis JSONB NOT NULL DEFAULT '{}',
    solving_time_analysis JSONB NOT NULL DEFAULT '{}',
    created_at TIMESTAMP NOT NULL DEFAULT now(),
    updated_at TIMESTAMP NOT NULL DEFAULT now()
);

CREATE TABLE analytics (
    id SERIAL PRIMARY KEY,
    scope VARCHAR(32) NOT NULL,
    scope_id INTEGER NOT NULL,
    metric VARCHAR(120) NOT NULL,
    payload JSONB NOT NULL DEFAULT '{}',
    created_at TIMESTAMP NOT NULL DEFAULT now(),
    updated_at TIMESTAMP NOT NULL DEFAULT now()
);

CREATE TABLE textbook_uploads (
    id SERIAL PRIMARY KEY,
    teacher_id INTEGER REFERENCES teachers(id),
    file_name VARCHAR(320) NOT NULL,
    subject VARCHAR(120) NOT NULL,
    grade INTEGER NOT NULL,
    chapters JSONB NOT NULL DEFAULT '[]',
    extracted_text_preview TEXT,
    status VARCHAR(32) NOT NULL DEFAULT 'processed',
    created_at TIMESTAMP NOT NULL DEFAULT now(),
    updated_at TIMESTAMP NOT NULL DEFAULT now()
);
