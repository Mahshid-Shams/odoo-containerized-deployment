# Odoo Containerized Deployment

A personal DevOps project demonstrating automated container image builds, application deployment, persistent storage, network isolation, and credential management using rootless Podman and Buildah.

## Project Overview

This project implements two independent Odoo environments:

- **Base Odoo:** Standard Odoo 19 with PostgreSQL 16.
- **OCA-enabled Odoo:** An extended Odoo image containing 122 Odoo Community Association modules, with a separate PostgreSQL database.

Both environments are deployed using automated Bash scripts and dedicated Podman pods.

## Technology Stack

| Technology | Purpose |
|---|---|
| Linux / Ubuntu | Deployment environment |
| Podman | Rootless container and pod management |
| Buildah | Custom container image creation |
| Odoo 19 | ERP application |
| PostgreSQL 16 | Relational database |
| Bash | Deployment and testing automation |
| GnuPG | AES-256 credential encryption |
| Git | Version control |

## Architecture

```mermaid
flowchart TD
    Client[Local Browser]

    Client -->|localhost:8069| A
    Client -->|localhost:8070| E

    subgraph Base["Base Odoo Pod"]
        A[Odoo 19]
        B[PostgreSQL 16]
        C[(Odoo Filestore)]
        D[(PostgreSQL Data)]

        A -->|5432| B
        A --> C
        B --> D
    end

    subgraph OCA["OCA-enabled Odoo Pod"]
        E[Odoo 19 + OCA Modules]
        F[PostgreSQL 16]
        G[(OCA Filestore)]
        H[(PostgreSQL Data)]

        E -->|5432| F
        E --> G
        F --> H
    end

    S[Podman Secrets]
    S -.-> A
    S -.-> B
    S -.-> E
    S -.-> F
```

Each pod contains an Odoo application container, a PostgreSQL container, and an infrastructure container.

The application and database share the pod network, while each environment maintains independent persistent storage.

## Key Features

- Rootless container execution.
- Automated custom image builds using Buildah.
- Independent application and database environments.
- Automated download of public OCA modules.
- Persistent PostgreSQL and Odoo filestore volumes.
- Credential injection using Podman secrets.
- Loopback-only application port bindings.
- Automated application and database health checks.
- Database and filestore persistence testing.
- AES-256 encrypted credential backups.
- Git and container build context exclusions for sensitive files.

## Repository Structure

```text
odoo-containerized-deployment/
├── Containerfile
├── Containerfile.oca
├── .containerignore
├── .env.example
├── .gitignore
├── README.md
└── scripts/
    ├── build-images.sh
    ├── deploy.sh
    ├── download-oca.sh
    ├── encrypt-credentials.sh
    ├── health-check.sh
    └── test-persistence.sh
```

## Prerequisites

- Linux or WSL2 with Ubuntu
- Podman
- Buildah
- Git
- Bash
- GnuPG
- curl
- Sufficient disk space for container images and volumes

## Deployment Guide

### 1. Clone the repository

```bash
git clone https://github.com/Mahshid-Shams/odoo-containerized-deployment.git
cd odoo-containerized-deployment
```

### 2. Configure local credentials

```bash
cp .env.example .env
chmod 600 .env
nano .env
```

Replace the password placeholders with strong, unique values.

The `.env` file is excluded from version control and must not be committed.

### 3. Build the container images

```bash
bash scripts/build-images.sh
```

The build script downloads OCA modules and creates two local images:

- `localhost/odoo-base:dev`
- `localhost/odoo-oca:dev`

### 4. Deploy the environments

```bash
podman pull docker.io/library/postgres:16
bash scripts/deploy.sh
```

### 5. Access Odoo

| Environment | URL |
|---|---|
| Base Odoo | http://localhost:8069 |
| OCA-enabled Odoo | http://localhost:8070 |

Both application ports are bound to the local loopback interface.

## Persistent Storage

| Volume | Purpose |
|---|---|
| odoo-base-postgres-data | Base PostgreSQL database |
| odoo-base-filestore | Base Odoo application data |
| odoo-oca-postgres-data | OCA PostgreSQL database |
| odoo-oca-filestore | OCA Odoo application data |

The official Odoo image also creates anonymous volumes for `/mnt/extra-addons`.

These volumes must be considered when updating application images or recreating containers.

## OCA Integration

The extended Odoo image includes modules downloaded from the public OCA repositories:

- [server-tools](https://github.com/OCA/server-tools)
- [server-ux](https://github.com/OCA/server-ux)
- [partner-contact](https://github.com/OCA/partner-contact)

The download script uses the Odoo 19.0 branches.

During validation, 122 module manifests were identified in the custom image and running container. All 122 module names were also found in the Odoo database registry.

Individual module installation and functionality are outside the current testing scope.

## Health Checks

```bash
bash scripts/health-check.sh
```

The script verifies:

- PostgreSQL connection readiness.
- HTTP availability of both Odoo applications.
- Successful responses from the Odoo login endpoints.

## Persistence Testing

```bash
bash scripts/test-persistence.sh
```

The persistence test:

1. Inserts a test record into PostgreSQL.
2. Creates a test file in the Odoo persistent volume.
3. Stops and restarts the corresponding pod.
4. Verifies that the database record and test file remain available.

The test creates persistent test data and is intended for development environments.

## Credential Management

The deployment uses Podman secrets to provide database passwords and Odoo configuration files to the containers.

Local credentials can also be encrypted using GnuPG:

```bash
bash scripts/encrypt-credentials.sh
```

This creates `credentials.env.gpg` using AES-256 symmetric encryption.

The original `.env` file remains available for deployment.

Both credential files are excluded from Git and the container build context.

## Security Considerations

- Containers run using rootless Podman.
- PostgreSQL ports are not published to the host.
- Odoo application ports are bound to `127.0.0.1`.
- Credentials are supplied through Podman secrets.
- Local credential files use permission `600`.
- Sensitive files are excluded from version control.
- Git history was checked for sensitive filenames and common credential patterns.

## Testing and Validation

The deployment was tested using Ubuntu 24.04 LTS on WSL2.

| Component | Result |
|---|---|
| Base image build | Passed |
| OCA image build | Passed |
| Base Odoo deployment | Passed |
| OCA Odoo deployment | Passed |
| PostgreSQL readiness | Passed |
| HTTP health checks | HTTP 200 |
| Database persistence after pod restart | Passed |
| Filestore persistence after pod restart | Passed |
| Application health after restart | Passed |
| OCA modules in running container | 122 |
| OCA modules registered in database | 122 |
| GPG encryption and decryption | Passed |
| Decrypted credential integrity | Passed |
| Credential file permissions | Passed |
| Loopback port binding | Passed |
| Git repository integrity | Passed |
| Bash script syntax validation | Passed |

## Known Limitations

This project is intended for local development and technical demonstration rather than production deployment.

- Default Odoo administrator credentials must be changed before external deployment.
- Podman secrets use the default file-based driver and are not encrypted at rest by this project.
- The original plaintext `.env` file is retained.
- Both environments currently use the same configured database and master passwords.
- Individual OCA module installation and functionality have not been tested.
- Persistence tests cover pod stop/start operations, not container recreation or disaster recovery.
- HTTP health checks verify endpoint availability, not authenticated application functionality.
- TLS, reverse proxy configuration, monitoring, and automated database backups are not implemented.
- Deployment scripts are intended for initial provisioning rather than fully idempotent infrastructure management.
- Image tags and OCA branches are not pinned to immutable versions.

## Future Improvements

- Automated CI/CD pipeline.
- Ansible-based deployment automation.
- Reverse proxy with HTTPS.
- Application monitoring and centralized logging.
- Automated PostgreSQL backup and recovery.
- Independent credentials for each environment.
- Improved deployment lifecycle and secret rotation.
- Immutable image and dependency version pinning.

## Author

**Mahshid Shams**

Personal DevOps portfolio project focused on Linux, containerization, infrastructure automation, and secure application deployment.
