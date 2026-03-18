-- =========================
-- EXTENSIONS
-- =========================

CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- =========================
-- PROJECT
-- =========================

CREATE TABLE project (
    project_id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    parent_project_id UUID REFERENCES project(project_id) ON DELETE SET NULL,
    name VARCHAR(255) NOT NULL,
    created_at TIMESTAMP NOT NULL DEFAULT now()
);

CREATE INDEX idx_project_parent ON project(parent_project_id);

-- =========================
-- FOLDER
-- =========================

CREATE TABLE folder (
    folder_id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    project_id UUID NOT NULL REFERENCES project(project_id) ON DELETE CASCADE,
    parent_folder_id UUID REFERENCES folder(folder_id) ON DELETE SET NULL,
    name VARCHAR(255) NOT NULL
);

CREATE INDEX idx_folder_project ON folder(project_id);
CREATE INDEX idx_folder_parent ON folder(parent_folder_id);

-- =========================
-- USER & ROLE
-- =========================

CREATE TABLE app_user (
    user_id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    name VARCHAR(255),
    email VARCHAR(255) UNIQUE NOT NULL
);

CREATE TABLE role (
    role_id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    name VARCHAR(100) UNIQUE NOT NULL
);

CREATE TABLE user_project_role (
    user_id UUID REFERENCES app_user(user_id) ON DELETE CASCADE,
    project_id UUID REFERENCES project(project_id) ON DELETE CASCADE,
    role_id UUID REFERENCES role(role_id) ON DELETE CASCADE,
    PRIMARY KEY (user_id, project_id, role_id)
);

CREATE INDEX idx_upr_user ON user_project_role(user_id);
CREATE INDEX idx_upr_project ON user_project_role(project_id);

-- =========================
-- ITEM
-- =========================

CREATE TABLE item (
    item_id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    project_id UUID NOT NULL REFERENCES project(project_id) ON DELETE CASCADE,
    folder_id UUID REFERENCES folder(folder_id) ON DELETE SET NULL,
    number VARCHAR(100) NOT NULL,
    name VARCHAR(255) NOT NULL,
    item_type VARCHAR(50) NOT NULL, -- PART / ASSEMBLY / DOCUMENT
    created_at TIMESTAMP NOT NULL DEFAULT now()
);

CREATE UNIQUE INDEX ux_item_number ON item(number);
CREATE INDEX idx_item_project ON item(project_id);
CREATE INDEX idx_item_folder ON item(folder_id);
CREATE INDEX idx_item_proj_folder ON item(project_id, folder_id);

-- =========================
-- STATUS
-- =========================

CREATE TABLE status (
    status_id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    name VARCHAR(50) UNIQUE NOT NULL
);

-- Beispielwerte:
-- CREATED, IN_WORK, IN_REVIEW, RELEASED, ARCHIVED

-- =========================
-- ITEM REVISION
-- =========================

CREATE TABLE item_revision (
    item_revision_id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    item_id UUID NOT NULL REFERENCES item(item_id) ON DELETE CASCADE,
    revision VARCHAR(10) NOT NULL,
    status_id UUID NOT NULL REFERENCES status(status_id),
    created_by UUID REFERENCES app_user(user_id),
    created_at TIMESTAMP NOT NULL DEFAULT now(),
    released_at TIMESTAMP
);

CREATE INDEX idx_rev_item ON item_revision(item_id);
CREATE INDEX idx_rev_status ON item_revision(status_id);
CREATE INDEX idx_rev_created ON item_revision(created_at);

CREATE UNIQUE INDEX ux_item_revision 
ON item_revision(item_id, revision);

-- =========================
-- FILE
-- =========================

CREATE TABLE file (
    file_id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    file_name VARCHAR(255) NOT NULL,
    storage_path TEXT NOT NULL,
    created_at TIMESTAMP NOT NULL DEFAULT now()
);

-- =========================
-- FILE VERSION
-- =========================

CREATE TABLE file_version (
    file_version_id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    file_id UUID NOT NULL REFERENCES file(file_id) ON DELETE CASCADE,
    version_number INTEGER NOT NULL,
    checked_in_by UUID REFERENCES app_user(user_id),
    checked_in_at TIMESTAMP NOT NULL DEFAULT now(),
    comment TEXT
);

CREATE INDEX idx_file_version_file ON file_version(file_id);
CREATE INDEX idx_file_version_created ON file_version(checked_in_at);

CREATE UNIQUE INDEX ux_file_version 
ON file_version(file_id, version_number);

-- =========================
-- CHECKOUT
-- =========================

CREATE TABLE checkout (
    checkout_id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    file_version_id UUID NOT NULL REFERENCES file_version(file_version_id) ON DELETE CASCADE,
    checked_out_by UUID REFERENCES app_user(user_id),
    checked_out_at TIMESTAMP NOT NULL DEFAULT now()
);

CREATE UNIQUE INDEX ux_checkout_file ON checkout(file_version_id);
CREATE INDEX idx_checkout_file ON checkout(file_version_id);

-- =========================
-- ITEM REVISION ↔ FILE VERSION
-- =========================

CREATE TABLE item_revision_file (
    item_revision_id UUID REFERENCES item_revision(item_revision_id) ON DELETE CASCADE,
    file_version_id UUID REFERENCES file_version(file_version_id) ON DELETE CASCADE,
    PRIMARY KEY (item_revision_id, file_version_id)
);

CREATE INDEX idx_irf_rev ON item_revision_file(item_revision_id);
CREATE INDEX idx_irf_file_version ON item_revision_file(file_version_id);

-- =========================
-- BOM (STRUCTURE EDGE)
-- =========================

CREATE TABLE structure_edge (
    edge_id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    parent_item_revision_id UUID NOT NULL REFERENCES item_revision(item_revision_id) ON DELETE CASCADE,
    child_item_revision_id UUID NOT NULL REFERENCES item_revision(item_revision_id) ON DELETE CASCADE,
    quantity DOUBLE PRECISION NOT NULL,
    unit VARCHAR(20) NOT NULL
);

CREATE INDEX idx_bom_parent ON structure_edge(parent_item_revision_id);
CREATE INDEX idx_bom_child ON structure_edge(child_item_revision_id);

-- =========================
-- DOCUMENT REFERENCE
-- =========================

CREATE TABLE document_reference (
    reference_id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    parent_item_revision_id UUID NOT NULL REFERENCES item_revision(item_revision_id) ON DELETE CASCADE,
    document_item_revision_id UUID NOT NULL REFERENCES item_revision(item_revision_id) ON DELETE CASCADE,
    type VARCHAR(50)
);

CREATE INDEX idx_doc_parent ON document_reference(parent_item_revision_id);
CREATE INDEX idx_doc_doc ON document_reference(document_item_revision_id);