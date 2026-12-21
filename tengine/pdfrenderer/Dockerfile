FROM java_base

ENV JAVA_OPTS_CONTAINER_FLAGS=-XX:MaxRAMPercentage=80

EXPOSE 8090

ARG ALFRESCO_PDFRENDERER_GROUP_NAME
ARG ALFRESCO_PDFRENDERER_GROUP_ID
ARG ALFRESCO_PDFRENDERER_USER_NAME
ARG ALFRESCO_PDFRENDERER_USER_ID
ARG TARGETARCH

RUN --mount=type=bind,from=tengine_pdfrenderer_distribution,target=/dist \
    [ "$TARGETARCH" == 'arm64' ] && export PDFARCH='-arm'; \
    PKG_MGR=$(command -v dnf || command -v microdnf) && \
    $PKG_MGR install -y tar && \
    $PKG_MGR clean all && rm -rf /var/cache/dnf /var/cache/yum && \
    tar xzf /dist/*-linux${PDFARCH}.tgz -C /usr/bin alfresco-pdf-renderer

COPY --from=tengine_pdfrenderer_distribution alfresco-transform-pdf-renderer*.jar /opt/app.jar

RUN groupadd -g ${ALFRESCO_PDFRENDERER_GROUP_ID} ${ALFRESCO_PDFRENDERER_GROUP_NAME} && \
    useradd -u ${ALFRESCO_PDFRENDERER_USER_ID} -g ${ALFRESCO_PDFRENDERER_GROUP_NAME} ${ALFRESCO_PDFRENDERER_USER_NAME} && \
    chgrp ${ALFRESCO_PDFRENDERER_GROUP_NAME} /opt/app.jar

USER ${ALFRESCO_PDFRENDERER_USER_NAME}

HEALTHCHECK --interval=20s --timeout=10s --retries=3 --start-period=30s \
  CMD curl -f http://localhost:8090/live || exit 1

COPY entrypoint.sh /entrypoint.sh
CMD ["/entrypoint.sh"]
