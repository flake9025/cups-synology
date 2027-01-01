FROM debian:12-slim

RUN apt-get update && apt-get install -y --no-install-recommends \
        cups cups-client cups-filters printer-driver-brlaser \
        ghostscript usbutils ca-certificates \
    && rm -rf /var/lib/apt/lists/*

COPY cupsd.conf /etc/cups/cupsd.conf
COPY entrypoint.sh /entrypoint.sh
RUN sed -i 's/\r$//' /entrypoint.sh /etc/cups/cupsd.conf && chmod +x /entrypoint.sh

EXPOSE 631
VOLUME ["/etc/cups", "/var/spool/cups"]
ENTRYPOINT ["/entrypoint.sh"]
