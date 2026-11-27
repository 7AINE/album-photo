-- ==========================================
-- ALBUM PHOTO M2L - BASE DE DONNÉES
-- BTS SIO SLAM - MySQL / MariaDB
-- ==========================================

CREATE DATABASE IF NOT EXISTS album_photo_m2l
    CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;

USE album_photo_m2l;

-- ==========================================
-- 1. TABLE UTILISATEUR
-- ==========================================
CREATE TABLE IF NOT EXISTS utilisateur (
    id_utilisateur INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    nom VARCHAR(100) NOT NULL,
    prenom VARCHAR(100) NOT NULL,
    pseudo VARCHAR(50) NOT NULL UNIQUE,
    email VARCHAR(255) NOT NULL UNIQUE,
    mot_de_passe VARCHAR(255) NOT NULL,
    role ENUM('membre', 'admin') NOT NULL DEFAULT 'membre',
    date_inscription DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB;

-- ==========================================
-- 2. TABLE PAGE (ALBUM)
-- ==========================================
CREATE TABLE IF NOT EXISTS page (
    id_page INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    titre VARCHAR(150) NOT NULL,
    description TEXT NULL,
    date_creation DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB;

-- ==========================================
-- 3. TABLE PHOTO
-- ==========================================
CREATE TABLE IF NOT EXISTS photo (
    id_photo INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    nom_fichier VARCHAR(255) NOT NULL,
    type_mime VARCHAR(30) NOT NULL,
    legende VARCHAR(255) NOT NULL,
    date_ajout DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    statut_suppression ENUM('actif', 'en_attente') NOT NULL DEFAULT 'actif',
    date_demande_suppression DATETIME NULL,
    id_utilisateur INT UNSIGNED NOT NULL,
    id_page INT UNSIGNED NOT NULL,
    INDEX idx_photo_page (id_page),
    INDEX idx_photo_purge (statut_suppression, date_demande_suppression),
    CONSTRAINT fk_photo_utilisateur FOREIGN KEY (id_utilisateur)
        REFERENCES utilisateur (id_utilisateur) ON DELETE RESTRICT,
    CONSTRAINT fk_photo_page FOREIGN KEY (id_page)
        REFERENCES page (id_page) ON DELETE RESTRICT
) ENGINE=InnoDB;

-- ==========================================
-- 4. TABLE COMMENTAIRE
-- ==========================================
CREATE TABLE IF NOT EXISTS commentaire (
    id_commentaire INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    contenu TEXT NOT NULL,
    date_commentaire DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    statut_suppression ENUM('actif', 'en_attente') NOT NULL DEFAULT 'actif',
    date_demande_suppression DATETIME NULL,
    id_utilisateur INT UNSIGNED NOT NULL,
    id_photo INT UNSIGNED NOT NULL,
    INDEX idx_commentaire_photo (id_photo),
    INDEX idx_commentaire_purge (statut_suppression, date_demande_suppression),
    CONSTRAINT fk_commentaire_utilisateur FOREIGN KEY (id_utilisateur)
        REFERENCES utilisateur (id_utilisateur) ON DELETE RESTRICT,
    CONSTRAINT fk_commentaire_photo FOREIGN KEY (id_photo)
        REFERENCES photo (id_photo) ON DELETE CASCADE
) ENGINE=InnoDB;

-- ==========================================
-- 5. ALBUMS DE DÉMONSTRATION
-- ==========================================
INSERT INTO page (titre, description)
SELECT 'Football', 'Rencontres et compétitions de football'
WHERE NOT EXISTS (SELECT 1 FROM page);

INSERT INTO page (titre, description)
SELECT 'Basketball', 'Tournois et événements de basketball'
WHERE NOT EXISTS (SELECT 1 FROM page WHERE titre = 'Basketball');

-- Pour créer votre premier administrateur :
-- 1. Inscrivez un compte normalement sur le site.
-- 2. Remplacez le pseudo ci-dessous par le vôtre dans phpMyAdmin :
-- UPDATE utilisateur SET role = 'admin' WHERE pseudo = 'votre_pseudo';

-- ==========================================
-- 6. ÉVÉNEMENT : PURGE AUTOMATIQUE APRÈS 15 JOURS
-- ==========================================
-- Le planificateur d'événements MySQL doit être activé (event_scheduler = ON).
-- Pour éviter de conserver un ancien événement de test à 2 minutes,
-- on remplace uniquement cet événement, sans toucher aux tables.

DROP EVENT IF EXISTS purge_album_m2l;

DELIMITER $$

CREATE EVENT purge_album_m2l
ON SCHEDULE EVERY 1 MINUTE
ENABLE
DO
BEGIN
    -- Supprimer les commentaires dont la demande date d'au moins 15 jours.
    DELETE FROM commentaire
    WHERE statut_suppression = 'en_attente'
      AND date_demande_suppression IS NOT NULL
      AND date_demande_suppression <= NOW() - INTERVAL 15 DAY;

    -- Supprimer les photos dont la demande date d'au moins 15 jours.
    -- Leurs commentaires associés sont supprimés via ON DELETE CASCADE.
    DELETE FROM photo
    WHERE statut_suppression = 'en_attente'
      AND date_demande_suppression IS NOT NULL
      AND date_demande_suppression <= NOW() - INTERVAL 15 DAY;
END$$

DELIMITER ;

-- ==========================================
-- 7. VÉRIFICATION DANS PHPMYADMIN
-- ==========================================
-- SHOW VARIABLES LIKE 'event_scheduler';
-- SHOW EVENTS FROM album_photo_m2l;
--
-- Si event_scheduler est OFF, l'administrateur du serveur peut exécuter :
-- SET GLOBAL event_scheduler = ON;
-- Pour rendre ce réglage permanent : configuration MySQL (my.ini).
--
-- ATTENTION : cet événement supprime les lignes SQL, mais ne supprime
-- PAS les fichiers images physiques dans storage/photos/.
