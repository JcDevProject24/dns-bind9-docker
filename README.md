# Práctica DNS - Servidor BIND9 con Docker

Servidor DNS autoritario para el dominio `empresa.local`.

## Estructura

```
DNS/
├── docker-compose.yml      # Levanta el servidor
├── Dockerfile              # Imagen servidor DNS
├── config/
│   ├── named.conf.options  # Configuración global BIND9
│   ├── named.conf.local    # Definición de zonas
│   ├── db.empresa.local    # Zona directa
│   └── db.192.168.1        # Zona inversa
├── INFORME_TECNICO.md      # Documentación completa
└── README.md               # Este archivo
```

## Uso rápido

### 1. Levantar el entorno

```bash
docker compose up -d --build
```

### 2. Entrar al servidor

```bash
docker compose exec dns-server bash
```

### 3. Ver configuración, validar y probar (dentro del servidor)

```bash
# Ver archivos de configuración
cat /etc/bind/named.conf
cat /etc/bind/named.conf.options
cat /etc/bind/named.conf.local
cat /etc/bind/zones/db.empresa.local
cat /etc/bind/zones/db.192.168.1

# Validar configuración
named-checkconf /etc/bind/named.conf
named-checkzone empresa.local /etc/bind/zones/db.empresa.local

# Pruebas de resolución
dig @localhost www.empresa.local
dig @localhost -x 192.168.1.20
dig @localhost empresa.local MX

# Salir del servidor
exit
```

### 4. Detener

```bash
docker compose down
```

## Registros DNS configurados

| Nombre | Tipo | Valor |
|--------|------|-------|
| ns1 | A | 192.168.1.10 |
| www | A | 192.168.1.20 |
| mail | A | 192.168.1.30 |
| db | A | 192.168.1.40 |
| app | A | 192.168.1.50 |
| ftp | CNAME | www |
| webmail | CNAME | mail |
| @ | MX | mail (pri 10) |

## Documentación

Ver `INFORME_TECNICO.md` para:
- Teoría DNS (estructura, registros, funcionamiento)
- Configuración detallada
- Manual de mantenimiento
- Comandos de diagnóstico
