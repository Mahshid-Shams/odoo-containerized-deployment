# Odoo Containerized Deployment

A personal DevOps project focused on deploying Odoo and PostgreSQL using rootless Podman and Buildah.

## Project Overview

This project explores container image creation, persistent storage, container networking, application deployment, and secure credential management in a Linux environment.

The architecture consists of two independent environments:

- A base Odoo deployment with PostgreSQL.
- An extended Odoo deployment with Odoo Community Association (OCA) modules and a separate PostgreSQL database.

## Technologies

- Linux
- Podman
- Buildah
- Odoo
- PostgreSQL
- Python
- Bash
- GnuPG
- Git

## Architecture

Each environment runs within a separate Podman pod. The Odoo and PostgreSQL containers share the same pod network and use dedicated persistent volumes.

```mermaid
flowchart TD
    subgraph Base["Base Odoo Pod"]
        A[Odoo] --> B[PostgreSQL]
        A --> C[Odoo Filestore Volume]
        B --> D[PostgreSQL Data Volume]
    end

    subgraph OCA["OCA-enabled Odoo Pod"]
        E[Odoo + OCA] --> F[PostgreSQL]
        E --> G[OCA Filestore Volume]
        F --> H[OCA PostgreSQL Data Volume]
    end
```

## Project Objectives

- Build a base Odoo container image.
- Extend the base image with compatible OCA modules.
- Deploy Odoo and PostgreSQL using rootless Podman.
- Configure persistent database and filestore storage.
- Validate data persistence across container restarts.
- Implement application health checks.
- Explore encrypted credential management using GPG.
- Document the deployment process.

## Security Considerations

- Rootless container execution.
- Separation of application and database storage.
- Independent deployment environments.
- No hardcoded credentials in version-controlled files.
- Encrypted storage of sensitive credentials.

## Project Status

Under development. Deployment configurations, scripts, and validation tests will be added progressively.

## Author

Mahshid Shams
