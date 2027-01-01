FROM eclipse-temurin:21-jre
RUN apt-get update && apt-get install -y --no-install-recommends unzip curl \
    && curl -fsSL --retry 3 https://download.oracle.com/otn_software/java/ords/ords-latest.zip -o /tmp/ords.zip \
    && unzip -q /tmp/ords.zip -d /opt/ords && rm /tmp/ords.zip \
    && chmod +x /opt/ords/bin/ords
ENV PATH="/opt/ords/bin:${PATH}" ORDS_CONFIG=/etc/ords
COPY start.sh /start.sh
ENTRYPOINT ["bash", "/start.sh"]
