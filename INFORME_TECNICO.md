# Informe Técnico: Configuración de Servidor DNS en Ubuntu

## Tarea 1: Investigación de la Estructura DNS

### 1.1 Qué es DNS y su función

**DNS (Domain Name System)** es un sistema de nomenclatura jerárquico y distribuido que traduce nombres de dominio legibles por humanos (ej: www.google.com) a direcciones IP numéricas (ej: 142.250.184.4). Sin DNS, tendríamos que memorizar direcciones IP para acceder a cualquier servicio en Internet.

> Referencia oficial: [RFC 1035 - Domain Names](https://datatracker.ietf.org/doc/html/rfc1035)

**Función principal:** Actúa como la "agenda telefónica" de Internet, permitiendo que los usuarios accedan a recursos usando nombres fáciles de recordar en lugar de direcciones numéricas.

### 1.2 Estructura jerárquica

El DNS se organiza en una estructura de árbol invertido:

```
                    . (raíz)
                      |
         +-----------+-----------+
         |           |           |
        com         org         es    ← TLD (Top Level Domain)
         |           |           |
      google     wikipedia   empresa  ← Dominio segundo nivel
         |           |           |
        www         es         www    ← Subdominio
```

- **Dominio raíz (.)**: Nivel más alto de la jerarquía, gestionado por ICANN. Los servidores raíz son 13 en todo el mundo (nombrados de A a M).
- **TLD (Top Level Domain)**: Dominios de primer nivel como .com, .org, .es, .net. Se dividen en genéricos (gTLD) y de código de país (ccTLD).
- **Segundo nivel**: El nombre que registras, como google.com o empresa.es.
- **Subdominios**: Divisiones adicionales como www, mail, ftp que crea el propietario del dominio.

> Referencia: [ICANN - How DNS Works](https://www.icann.org/resources/pages/what-2012-02-25-en)

### 1.3 Tipos de registros DNS principales

| Registro | Función | Ejemplo |
|----------|---------|---------|
| **A** | Asocia nombre a dirección IPv4 | www → 192.168.1.20 |
| **AAAA** | Asocia nombre a dirección IPv6 | www → 2001:db8::1 |
| **MX** | Define servidor de correo del dominio | empresa.local → mail.empresa.local |
| **CNAME** | Crea un alias que apunta a otro nombre | ftp → www.empresa.local |
| **NS** | Indica qué servidor DNS es autoritario para la zona | empresa.local → ns1.empresa.local |
| **SOA** | Start of Authority - información de la zona (serial, TTLs, admin) | Obligatorio en cada zona |
| **PTR** | Resolución inversa (IP → nombre) | 192.168.1.20 → www.empresa.local |
| **TXT** | Texto arbitrario, usado para SPF, DKIM, verificaciones | "v=spf1 mx -all" |

> Referencia: [Cloudflare - DNS Record Types](https://www.cloudflare.com/learning/dns/dns-records/)

### 1.4 Tipos de servidores DNS

- **Servidor Autoritario**: Contiene la información oficial y definitiva de una zona DNS. Cuando se le pregunta por un dominio que gestiona, responde con autoridad (flag AA en la respuesta).

- **Servidor Recursivo**: Recibe consultas de clientes y se encarga de resolver completamente la petición, preguntando a otros servidores si es necesario hasta obtener la respuesta final.

- **Servidor Caché**: Almacena temporalmente las respuestas de consultas anteriores para acelerar futuras peticiones y reducir tráfico de red. El tiempo que guarda cada respuesta depende del TTL.

### 1.5 Proceso de resolución de nombres

Existen dos tipos de consultas DNS:

**Query recursiva**: El cliente pide al servidor que resuelva completamente la consulta. El servidor debe devolver la respuesta final o un error, nunca una referencia a otro servidor.

**Query iterativa**: El servidor responde con la mejor información que tiene. Si no conoce la respuesta, devuelve una referencia al siguiente servidor que podría saberlo.

**Proceso típico de resolución:**

```
1. Usuario escribe www.empresa.com en el navegador
2. El SO consulta al resolver local (configurado en /etc/resolv.conf)
3. Si no está en caché, el resolver pregunta a un Root Server
4. El Root Server responde: "No sé, pero .com lo gestiona este servidor TLD"
5. El resolver pregunta al servidor TLD de .com
6. El TLD responde: "empresa.com lo gestiona ns1.empresa.com (IP: x.x.x.x)"
7. El resolver pregunta al servidor autoritario de empresa.com
8. El servidor autoritario responde con la IP de www.empresa.com
9. El resolver devuelve la respuesta al cliente y la guarda en caché
```

### 1.6 Propagación DNS

La **propagación DNS** es el proceso por el cual los cambios realizados en los registros DNS se distribuyen por todos los servidores DNS del mundo.

**¿Por qué tarda?**

Cuando modificas un registro DNS:
1. El cambio se aplica inmediatamente en tu servidor autoritario
2. Sin embargo, otros servidores DNS tienen copias en caché de la información antigua
3. Estas copias se mantienen hasta que expire el **TTL (Time To Live)**
4. Solo cuando el TTL expira, los servidores solicitan información actualizada

**Tiempos típicos:**
- TTL bajo (300 segundos): Propagación en ~5 minutos
- TTL estándar (86400 segundos = 1 día): Propagación en 24-48 horas
- Algunos ISPs ignoran el TTL y cachean más tiempo

**Consejo práctico:** Antes de hacer cambios importantes, reduce el TTL a un valor bajo (300) y espera a que se propague. Luego haz el cambio. Después puedes volver a subir el TTL.

> Referencia: [Cloudflare - DNS Propagation](https://www.cloudflare.com/learning/dns/dns-propagation/)

---

## Tarea 2: Instalación y Configuración

### 2.1 Instalación de BIND9

BIND (Berkeley Internet Name Domain) es el servidor DNS más utilizado en Internet. La versión actual es BIND9.

```bash
# Actualizar repositorios e instalar BIND9
sudo apt update
sudo apt install bind9 bind9-utils dnsutils

# Verificar versión instalada
named -v

# Comprobar estado del servicio
sudo systemctl status bind9
```

> Documentación oficial: [ISC BIND9](https://www.isc.org/bind/)
> Video tutorial: [DNS con BIND en Ubuntu](https://www.youtube.com/watch?v=jq5potgQ7_k)

### 2.2 Archivos de configuración principales

![Contenido de /etc/bind/](Imagenes/etc_bind.png)

| Archivo | Función |
|---------|---------|
| `/etc/bind/named.conf` | Archivo principal que incluye los demás |
| `/etc/bind/named.conf.options` | Opciones globales del servidor |
| `/etc/bind/named.conf.local` | Definición de zonas locales |
| `/etc/bind/zones/db.empresa.local` | Archivo de zona directa |
| `/etc/bind/zones/db.192.168.1` | Archivo de zona inversa |

### 2.3 Configuración realizada

**named.conf** - Archivo principal:

![named.conf](Imagenes/named_conf.png)

**named.conf.options** - Parámetros globales:

![named.conf.options](Imagenes/named_conf_options.png)

```
options {
    listen-on { any; };      // Escuchar en todas las interfaces de red
    allow-query { any; };    // Permitir consultas desde cualquier IP
    recursion no;            // Servidor autoritario, no resuelve consultas externas
};
```

**named.conf.local** - Definición de zonas:

![named.conf.local](Imagenes/named_conf_local.png)

```
zone "empresa.local" {
    type master;             // Este servidor es el principal de la zona
    file "/etc/bind/zones/db.empresa.local";
};

zone "1.168.192.in-addr.arpa" {
    type master;             // Zona inversa para 192.168.1.x
    file "/etc/bind/zones/db.192.168.1";
};
```

### 2.4 Explicación de los archivos de zona

#### Zona directa: db.empresa.local

Este archivo permite la **resolución directa**: convertir nombres a direcciones IP.

![Zona directa](Imagenes/zona_directa.png)

**Contenido y explicación:**

```
$TTL    86400                    ; TTL por defecto: 1 día (86400 segundos)

; Registro SOA (Start of Authority) - Obligatorio, define la autoridad de la zona
@       IN      SOA     ns1.empresa.local. admin.empresa.local. (
                        2024010101      ; Serial - Se incrementa con cada cambio
                        3600            ; Refresh - Cada cuánto el secundario sincroniza
                        1800            ; Retry - Reintento si falla el refresh
                        604800          ; Expire - Cuándo dejar de responder sin contacto
                        86400 )         ; Minimum TTL - TTL para respuestas negativas

; Registro NS - Define el servidor de nombres autoritario
@       IN      NS      ns1.empresa.local.

; Registros A - Asocian nombres a IPs
ns1     IN      A       192.168.1.10    ; Servidor DNS
www     IN      A       192.168.1.20    ; Servidor web
mail    IN      A       192.168.1.30    ; Servidor de correo

; Registros CNAME - Alias
ftp     IN      CNAME   www.empresa.local.   ; ftp apunta a www

; Registro MX - Servidor de correo entrante
@       IN      MX      10 mail.empresa.local.  ; Prioridad 10
```

**Registros creados:**

| Nombre | Tipo | Valor | Finalidad |
|--------|------|-------|-----------|
| ns1 | A | 192.168.1.10 | Servidor DNS |
| www | A | 192.168.1.20 | Servidor web |
| mail | A | 192.168.1.30 | Servidor correo |
| db | A | 192.168.1.40 | Base de datos |
| app | A | 192.168.1.50 | Servidor aplicación |
| ftp | CNAME | www | Alias para FTP |
| webmail | CNAME | mail | Alias webmail |
| @ | MX | mail (prioridad 10) | Correo entrante |
| @ | TXT | "v=spf1 mx -all" | SPF anti-spam |

#### Zona inversa: db.192.168.1

Este archivo permite la **resolución inversa**: convertir direcciones IP a nombres. Es útil para:
- Verificación de correo electrónico (anti-spam)
- Logs más legibles (muestran nombres en vez de IPs)
- Diagnóstico de red

![Zona inversa](Imagenes/zona_inversa.png)

**¿Por qué se llama `1.168.192.in-addr.arpa`?**

La zona inversa usa el dominio especial `in-addr.arpa` y la IP se escribe al revés. Para la red 192.168.1.x:
- Se invierte: 1.168.192
- Se añade el sufijo: 1.168.192.in-addr.arpa

**Registros PTR creados:**

| IP | PTR | Nombre |
|----|-----|--------|
| 192.168.1.10 | ns1.empresa.local | DNS |
| 192.168.1.20 | www.empresa.local | Web |
| 192.168.1.30 | mail.empresa.local | Correo |
| 192.168.1.40 | db.empresa.local | BBDD |
| 192.168.1.50 | app.empresa.local | App |

---

## Tarea 3: Análisis de Requisitos de Ejecución

### 3.1 Registros necesarios para aplicaciones web

Para desplegar una aplicación web típica se necesitan:

1. **Registro A para el dominio principal**: `www.empresa.local → IP del servidor web`
2. **Registro A para APIs**: `api.empresa.local → IP del backend`
3. **CNAME para alias**: Cuando varios servicios comparten servidor
4. **MX si hay correo**: Para recibir emails en @empresa.local

### 3.2 Parámetros TTL configurados

| Parámetro | Valor | Justificación |
|-----------|-------|---------------|
| TTL general | 86400 (1 día) | Balance entre rendimiento de caché y tiempo de propagación |
| Refresh | 3600 (1 hora) | Frecuencia con que servidores secundarios sincronizan |
| Retry | 1800 (30 min) | Tiempo de espera para reintentar si falla el refresh |
| Expire | 604800 (1 semana) | Tiempo máximo que un secundario sirve datos sin contactar al master |

### 3.3 Relación con otros servicios: DHCP y Router

En un entorno de red completo, el servidor DNS trabaja junto con otros servicios:

**Servidor DHCP**: Asigna automáticamente direcciones IP a los equipos que se conectan a la red. Normalmente también informa a los clientes de qué servidor DNS usar.

**Router Linux**: Una máquina Ubuntu Server puede configurarse como router para que los equipos de la red interna accedan a Internet a través de ella. Esto se combina con el servidor DNS local para resolver tanto dominios internos como externos.

> Video tutorial DHCP: [Configurar DHCP en Ubuntu](https://www.youtube.com/watch?v=_z3CqCrICyw)

---

## Tarea 4: Pruebas y Validación

### 4.1 Validación de configuración

Antes de iniciar el servicio, validamos que no hay errores de sintaxis:

```bash
# Validar configuración principal
named-checkconf /etc/bind/named.conf

# Validar zona directa
named-checkzone empresa.local /etc/bind/zones/db.empresa.local

# Validar zona inversa
named-checkzone 1.168.192.in-addr.arpa /etc/bind/zones/db.192.168.1
```

![Validación de zona](Imagenes/named_checkzone.png)

### 4.2 Pruebas de resolución

Primero entramos al servidor: `docker compose exec dns-server bash`

Luego ejecutamos:

```bash
# Resolución directa (registro A)
dig @localhost www.empresa.local

# Resolución inversa (registro PTR)
dig @localhost -x 192.168.1.20

# Registro MX (correo)
dig @localhost empresa.local MX
```

### 4.3 Resultados esperados

**Resolución directa** - debe mostrar la IP:

![Resolución directa](Imagenes/dig_www.png)

```
;; ANSWER SECTION:
www.empresa.local.    86400   IN  A   192.168.1.20
```

**Resolución inversa** - debe mostrar el nombre:

![Resolución inversa](Imagenes/dig_inversa.png)

```
;; ANSWER SECTION:
20.1.168.192.in-addr.arpa. 86400 IN PTR www.empresa.local.
```

**Registro MX** - debe mostrar servidor de correo:

![Registro MX](Imagenes/dig_mx.png)

```
;; ANSWER SECTION:
empresa.local.    86400   IN  MX  10 mail.empresa.local.
```

---

## Tarea 5: Manual de Mantenimiento

### 5.1 Añadir nuevo registro

1. Editar `/etc/bind/zones/db.empresa.local`
2. Añadir el registro (ej: `nuevo IN A 192.168.1.60`)
3. **Incrementar el serial** en el SOA (importante para que se propague)
4. Validar: `named-checkzone empresa.local /etc/bind/zones/db.empresa.local`
5. Recargar: `sudo rndc reload`

### 5.2 Resolución de problemas comunes

| Problema | Causa probable | Solución |
|----------|----------------|----------|
| Zona no carga | Error de sintaxis | Ejecutar `named-checkzone` para ver el error |
| No resuelve | Servicio no iniciado | `systemctl restart bind9` |
| Respuesta antigua | Caché | Esperar TTL o ejecutar `rndc flush` |
| Puerto 53 ocupado | systemd-resolved activo | `systemctl stop systemd-resolved` |

### 5.3 Comandos útiles

```bash
# Recargar configuración sin reiniciar el servicio
sudo rndc reload

# Limpiar caché del servidor
sudo rndc flush

# Ver estado de una zona
sudo rndc zonestatus empresa.local
```

---

## Implementación en Entorno Virtualizado (Docker)

Esta práctica implementa el servidor DNS en un **entorno virtualizado usando Docker**, lo que permite:

- **Portabilidad**: Funciona en cualquier sistema con Docker instalado
- **Aislamiento**: No afecta la configuración DNS del sistema host
- **Reproducibilidad**: El mismo resultado en cualquier máquina

### Arquitectura

```
┌─────────────────────────────────────┐
│         Contenedor Docker           │
│                                     │
│  ┌─────────────────────────────┐    │
│  │       dns-server            │    │
│  │       (BIND9)               │    │
│  │       Puerto 5353           │    │
│  └─────────────────────────────┘    │
│              │                      │
│              ▼                      │
│  Zona: empresa.local                │
│  - ns1  → 192.168.1.10             │
│  - www  → 192.168.1.20             │
│  - mail → 192.168.1.30             │
│  - db   → 192.168.1.40             │
│  - app  → 192.168.1.50             │
└─────────────────────────────────────┘
```

### Uso

```bash
# Levantar el servidor
docker compose up -d --build

# Entrar al servidor
docker compose exec dns-server bash
```

Dentro del servidor:

```bash
# Ver archivos de configuración
cat /etc/bind/named.conf
cat /etc/bind/named.conf.options
cat /etc/bind/named.conf.local
cat /etc/bind/zones/db.empresa.local
cat /etc/bind/zones/db.192.168.1

# Validar configuración (si no muestra nada, es correcta)
named-checkconf /etc/bind/named.conf
named-checkzone empresa.local /etc/bind/zones/db.empresa.local

# Pruebas de resolución
dig @localhost www.empresa.local
dig @localhost -x 192.168.1.20
dig @localhost empresa.local MX

# Salir del servidor
exit
```

```bash
# Detener
docker compose down
```

---

## Referencias

- [ISC BIND9 - Documentación oficial](https://www.isc.org/bind/)
- [Ubuntu Server DNS Guide](https://ubuntu.com/server/docs/service-domain-name-service-dns)
- [RFC 1035 - Domain Names](https://datatracker.ietf.org/doc/html/rfc1035)
- [Cloudflare - How DNS Works](https://www.cloudflare.com/learning/dns/what-is-dns/)
- [Video: DNS con BIND en Ubuntu](https://www.youtube.com/watch?v=jq5potgQ7_k)
- [Video: Configurar DHCP en Ubuntu](https://www.youtube.com/watch?v=_z3CqCrICyw)
