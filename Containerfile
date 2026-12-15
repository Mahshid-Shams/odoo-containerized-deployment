FROM docker.io/library/odoo:19.0

USER root

RUN mkdir -p /mnt/extra-addons \
    && chown -R odoo:odoo /mnt/extra-addons

USER odoo

EXPOSE 8069

CMD ["odoo"]
