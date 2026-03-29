-- =========================
-- STATUS
-- =========================

INSERT INTO status (status_id, name) VALUES
(uuid_generate_v4(), 'CREATED'),
(uuid_generate_v4(), 'IN_WORK'),
(uuid_generate_v4(), 'IN_REVIEW'),
(uuid_generate_v4(), 'RELEASED'),
(uuid_generate_v4(), 'ARCHIVED');

-- =========================
-- USERS
-- =========================

INSERT INTO app_user (user_id, name, email) VALUES
(uuid_generate_v4(), 'Max Mustermann', 'max@example.com'),
(uuid_generate_v4(), 'Anna Schmidt', 'anna@example.com');

-- =========================
-- ROLES
-- =========================

INSERT INTO role (role_id, name) VALUES
(uuid_generate_v4(), 'ENGINEER'),
(uuid_generate_v4(), 'REVIEWER'),
(uuid_generate_v4(), 'ADMIN');

-- =========================
-- PROJECT
-- =========================

INSERT INTO project (project_id, name) VALUES
(uuid_generate_v4(), 'Auto Projekt');

-- =========================
-- FOLDER
-- =========================

INSERT INTO folder (folder_id, project_id, name)
SELECT uuid_generate_v4(), project_id, 'Baugruppen'
FROM project LIMIT 1;

INSERT INTO folder (folder_id, project_id, name)
SELECT uuid_generate_v4(), project_id, 'Bauteile'
FROM project LIMIT 1;

INSERT INTO folder (folder_id, project_id, name)
SELECT uuid_generate_v4(), project_id, 'Dokumente'
FROM project LIMIT 1;

-- =========================
-- ITEMS
-- =========================

-- Assembly (Auto)
INSERT INTO item (item_id, project_id, folder_id, number, name, item_type)
SELECT uuid_generate_v4(), p.project_id, f.folder_id, 'A-1000', 'Auto', 'ASSEMBLY'
FROM project p, folder f
WHERE f.name = 'Baugruppen'
LIMIT 1;

-- Part (Motor)
INSERT INTO item (item_id, project_id, folder_id, number, name, item_type)
SELECT uuid_generate_v4(), p.project_id, f.folder_id, 'P-2000', 'Motor', 'PART'
FROM project p, folder f
WHERE f.name = 'Bauteile'
LIMIT 1;

-- Part (Schraube)
INSERT INTO item (item_id, project_id, folder_id, number, name, item_type)
SELECT uuid_generate_v4(), p.project_id, f.folder_id, 'P-3000', 'Schraube', 'PART'
FROM project p, folder f
WHERE f.name = 'Bauteile'
LIMIT 1;

-- Document
INSERT INTO item (item_id, project_id, folder_id, number, name, item_type)
SELECT uuid_generate_v4(), p.project_id, f.folder_id, 'D-4000', 'Zeichnung Motor', 'DOCUMENT'
FROM project p, folder f
WHERE f.name = 'Dokumente'
LIMIT 1;

-- =========================
-- ITEM REVISIONS (Rev A)
-- =========================

INSERT INTO item_revision (item_revision_id, item_id, revision, status_id)
SELECT uuid_generate_v4(), item_id, 'A', s.status_id
FROM item, status s
WHERE s.name = 'IN_WORK';

-- =========================
-- FILES
-- =========================

INSERT INTO file (file_id, file_name, storage_path)
VALUES
(uuid_generate_v4(), 'motor.sldprt', '/files/motor.sldprt'),
(uuid_generate_v4(), 'schraube.sldprt', '/files/schraube.sldprt'),
(uuid_generate_v4(), 'auto.sldasm', '/files/auto.sldasm'),
(uuid_generate_v4(), 'motor_zeichnung.pdf', '/files/motor.pdf');

-- =========================
-- FILE VERSIONS
-- =========================

INSERT INTO file_version (file_version_id, file_id, version_number)
SELECT uuid_generate_v4(), file_id, 1 FROM file;

-- =========================
-- LINK REVISION ↔ FILE
-- =========================

INSERT INTO item_revision_file (item_revision_id, file_version_id)
SELECT ir.item_revision_id, fv.file_version_id
FROM item_revision ir
JOIN file_version fv ON TRUE
LIMIT 4;

-- =========================
-- BOM STRUCTURE
-- =========================

-- Auto → Motor + Schraube

INSERT INTO structure_edge (edge_id, parent_item_revision_id, child_item_revision_id, quantity, unit)
SELECT 
    uuid_generate_v4(),
    parent.item_revision_id,
    child.item_revision_id,
    1,
    'pcs'
FROM item_revision parent, item_revision child, item p_item, item c_item
WHERE p_item.name = 'Auto'
AND c_item.name = 'Motor'
AND parent.item_id = p_item.item_id
AND child.item_id = c_item.item_id
LIMIT 1;

INSERT INTO structure_edge (edge_id, parent_item_revision_id, child_item_revision_id, quantity, unit)
SELECT 
    uuid_generate_v4(),
    parent.item_revision_id,
    child.item_revision_id,
    4,
    'pcs'
FROM item_revision parent, item_revision child, item p_item, item c_item
WHERE p_item.name = 'Auto'
AND c_item.name = 'Schraube'
AND parent.item_id = p_item.item_id
AND child.item_id = c_item.item_id
LIMIT 1;

-- =========================
-- DOCUMENT REFERENCE
-- =========================

-- Motor → Zeichnung

INSERT INTO document_reference (reference_id, parent_item_revision_id, document_item_revision_id, type)
SELECT 
    uuid_generate_v4(),
    motor_rev.item_revision_id,
    doc_rev.item_revision_id,
    'DRAWING'
FROM item_revision motor_rev, item_revision doc_rev, item m_item, item d_item
WHERE m_item.name = 'Motor'
AND d_item.name = 'Zeichnung Motor'
AND motor_rev.item_id = m_item.item_id
AND doc_rev.item_id = d_item.item_id
LIMIT 1;