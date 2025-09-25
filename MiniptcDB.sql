CREATE DATABASE SistemaEducativo;
GO

USE SistemaEducativo;
GO

CREATE TABLE Roles (
    RolID INT PRIMARY KEY IDENTITY(1,1),
    NombreRol VARCHAR(50) NOT NULL UNIQUE
);

CREATE TABLE Usuarios (
    UsuarioID INT PRIMARY KEY IDENTITY(1,1),
    Usuario VARCHAR(50) NOT NULL UNIQUE,
    PasswordHash VARCHAR(255) NOT NULL,
    RolID INT NOT NULL,
    CONSTRAINT FK_Usuarios_Roles FOREIGN KEY (RolID) 
        REFERENCES Roles(RolID) ON DELETE CASCADE
);

CREATE TABLE Estudiantes (
    EstudianteID INT PRIMARY KEY IDENTITY(1,1),
    UsuarioID INT NOT NULL UNIQUE,
    Nombre VARCHAR(100) NOT NULL,
    Apellido VARCHAR(100) NOT NULL,
    Email VARCHAR(100) NOT NULL UNIQUE,
    CONSTRAINT FK_Estudiantes_Usuarios FOREIGN KEY (UsuarioID) 
        REFERENCES Usuarios(UsuarioID) ON DELETE CASCADE
);

CREATE TABLE Profesores (
    ProfesorID INT PRIMARY KEY IDENTITY(1,1),
    UsuarioID INT NOT NULL UNIQUE,
    Nombre VARCHAR(100) NOT NULL,
    Apellido VARCHAR(100) NOT NULL,
    Email VARCHAR(100) NOT NULL UNIQUE,
    CONSTRAINT FK_Profesores_Usuarios FOREIGN KEY (UsuarioID) 
        REFERENCES Usuarios(UsuarioID) ON DELETE CASCADE
);

-- Primero crear Materias SIN la foreign key a Profesores
CREATE TABLE Materias (
    MateriaID INT PRIMARY KEY IDENTITY(1,1),
    NombreMateria VARCHAR(100) NOT NULL,
    ProfesorID INT NOT NULL
);

-- Crear Calificaciones SIN las foreign keys primero
CREATE TABLE Calificaciones (
    CalificacionID INT PRIMARY KEY IDENTITY(1,1),
    EstudianteID INT NOT NULL,
    MateriaID INT NOT NULL,
    Nota DECIMAL(5,2) NOT NULL CHECK (Nota >= 0 AND Nota <= 10),
    CONSTRAINT UQ_Calificaciones UNIQUE (EstudianteID, MateriaID)
);

-- 🔄 AHORA AGREGAR LAS FOREIGN KEYS EN ORDEN CORRECTO

-- 1. FK de Materias a Profesores
ALTER TABLE Materias
ADD CONSTRAINT FK_Materias_Profesores 
FOREIGN KEY (ProfesorID) 
REFERENCES Profesores(ProfesorID) 
ON DELETE CASCADE;

-- 2. FK de Calificaciones a Estudiantes
ALTER TABLE Calificaciones
ADD CONSTRAINT FK_Calificaciones_Estudiantes 
FOREIGN KEY (EstudianteID) 
REFERENCES Estudiantes(EstudianteID) 
ON DELETE CASCADE;

-- 3. FK de Calificaciones a Materias (con NO ACTION para evitar ciclos)
ALTER TABLE Calificaciones
ADD CONSTRAINT FK_Calificaciones_Materias 
FOREIGN KEY (MateriaID) 
REFERENCES Materias(MateriaID) 
ON DELETE NO ACTION;

-- =====================================
-- DATOS INICIALES
-- =====================================
INSERT INTO Roles (NombreRol) VALUES ('Administrador'), ('Profesor'), ('Estudiante');
GO

-- =====================================
-- TRIGGER PARA MANEJAR ELIMINACIÓN
-- =====================================
CREATE OR ALTER TRIGGER TRG_DeleteCalificacionesMaterias
ON Materias
INSTEAD OF DELETE  -- Usar INSTEAD OF en lugar de AFTER
AS
BEGIN
    SET NOCOUNT ON;

    -- Borrar calificaciones de las materias eliminadas primero
    DELETE FROM Calificaciones
    WHERE MateriaID IN (SELECT MateriaID FROM deleted);
    
    -- Luego borrar las materias
    DELETE FROM Materias
    WHERE MateriaID IN (SELECT MateriaID FROM deleted);
END;
GO

-- =====================================
-- DATOS DE PRUEBA (En orden correcto)
-- =====================================

-- 1. Insertar profesor
INSERT INTO Usuarios (Usuario, PasswordHash, RolID)
VALUES ('profesor1', '$2a$10$hash_de_prueba', 2);

INSERT INTO Profesores (UsuarioID, Nombre, Apellido, Email)
VALUES (SCOPE_IDENTITY(), 'Ana', 'López', 'ana@escuela.com');

-- 2. Insertar estudiante
INSERT INTO Usuarios (Usuario, PasswordHash, RolID)
VALUES ('estudiante1', '$2a$10$hash_de_prueba', 3);

INSERT INTO Estudiantes (UsuarioID, Nombre, Apellido, Email)
VALUES (SCOPE_IDENTITY(), 'Juan', 'Pérez', 'juan@escuela.com');

-- 3. Insertar materias
INSERT INTO Materias (NombreMateria, ProfesorID)
VALUES ('Matemáticas', 1), ('Física', 1);

-- 4. Insertar calificaciones
INSERT INTO Calificaciones (EstudianteID, MateriaID, Nota)
VALUES (1, 1, 9.5), (1, 2, 8.0);
GO

-- =====================================
-- PRUEBAS
-- =====================================
SELECT * FROM Roles;
SELECT * FROM Estudiantes;
SELECT * FROM Profesores;
SELECT * FROM Materias;
SELECT * FROM Calificaciones;

-- Probar eliminación de materia
DELETE FROM Materias WHERE MateriaID = 1;
SELECT * FROM Calificaciones; -- Las calificaciones de Matemáticas deberían haberse eliminado

IF EXISTS (SELECT name FROM sys.databases WHERE name = 'SistemaEducativo')
    DROP DATABASE SistemaEducativo;

