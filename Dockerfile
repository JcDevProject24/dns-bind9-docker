FROM ubuntu:24.04

RUN apt-get update && apt-get install -y \
    bind9 \
    bind9-utils \
    dnsutils \
    && rm -rf /var/lib/apt/lists/*

# Configuracion principal de BIND9
RUN echo 'include "/etc/bind/named.conf.options";' > /etc/bind/named.conf && \
    echo 'include "/etc/bind/named.conf.local";' >> /etc/bind/named.conf

# Crear directorio de zonas
RUN mkdir -p /etc/bind/zones

# Copiar configuracion
COPY config/named.conf.options /etc/bind/named.conf.options
COPY config/named.conf.local /etc/bind/named.conf.local
COPY config/db.empresa.local /etc/bind/zones/db.empresa.local
COPY config/db.192.168.1 /etc/bind/zones/db.192.168.1

# Permisos
RUN chown -R bind:bind /etc/bind

EXPOSE 53/tcp 53/udp

CMD ["named", "-g", "-c", "/etc/bind/named.conf", "-u", "bind"]
