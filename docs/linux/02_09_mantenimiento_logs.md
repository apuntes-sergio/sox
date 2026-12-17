---
title: Mantenimiento y control - Monitorización y logs
description: Redes híbridas. Linux Server e integración básica con Windows. Registros del sistema, monitorización y resolución de incidencias en Ubuntu Server
---

## Mantenimiento y control del servidor

Nuestro servidor `srvsergio-lnx` ya da servicio a ISCASOX: comparte las carpetas de los departamentos con los usuarios del dominio y hace una copia de seguridad cada noche. Ahora nos toca el trabajo diario del administrador: **saber qué está pasando** en el servidor y, cuando algo falla, **encontrar la causa** sin dar palos de ciego.

Para ello usaremos tres cosas:

| Qué | Para qué | Herramientas |
|-----|----------|--------------|
| **Registros** (*logs*) | Saber qué ha hecho cada servicio y qué errores ha tenido | `journalctl` |
| **Monitorización** | Ver cómo están la CPU, la memoria, los discos y la red | `uptime`, `free`, `df`, `du`, `htop`, `ss` |
| **Una metodología** | Resolver incidencias paso a paso | La escalera de comprobaciones |

!!!note "Equivalente en Windows"

    `journalctl` es el **Visor de eventos** de Linux, y `htop` hace el papel del **Administrador de tareas**.

### Instantáneas de este apartado

| Instantánea | Cuándo se crea |
|-------------|----------------|
| `09-copia-programada` | Al terminar el apartado anterior (punto de partida) |

En este apartado provocaremos un par de averías a propósito. Si algo se queda mal, volved a `09-copia-programada`.

---

## Fase 1. Consultar los registros con `journalctl`

En Ubuntu, casi todos los servicios envían sus mensajes a **journald**, el servicio de registro de systemd. Los consultamos con `journalctl`.

### Los registros de nuestros servicios

Lo que usaremos casi siempre es `-u` (*unit*): los mensajes de un servicio concreto.

```bash
journalctl -u smbd -n 20 --no-pager
journalctl -u winbind -n 20 --no-pager
journalctl -u copia-empresa -n 20 --no-pager
```

- `-u servicio`: solo los mensajes de ese servicio.
- `-n 20`: solo las 20 últimas líneas.
- `--no-pager`: muestra la salida directamente. Sin esta opción, `journalctl` abre un visor en el que avanzamos con la barra espaciadora, buscamos con `/` y salimos con `q`.

!!!success "Resultado esperado"

    En `copia-empresa` vemos los mensajes de la última copia (`Inicio de la copia`, `Fin de la copia`). En `smbd` y `winbind`, los arranques del servicio.

### Filtrar por tiempo, por arranque y por gravedad

```bash
journalctl --since today --no-pager | tail -20      # desde las 0:00 de hoy
journalctl --since "1 hour ago" --no-pager          # la última hora
journalctl -b --no-pager | head -20                 # desde el último arranque
journalctl --list-boots --no-pager                  # arranques registrados
journalctl -b -1 -n 30 --no-pager                   # final del arranque anterior
journalctl -p err -b --no-pager                     # solo errores de este arranque
```

Los niveles de gravedad, de más a menos grave, son `emerg`, `alert`, `crit`, `err`, `warning`, `notice`, `info` y `debug`. Con `-p err` vemos `err` y todos los más graves.

!!!tip "`-b -1`: qué pasó antes del reinicio"

    Si el servidor se ha reiniciado solo o ha dejado de responder, `journalctl -b -1` muestra los mensajes del **arranque anterior**: las últimas líneas suelen explicar qué pasó.

### Seguir los registros en directo

Con `-f` (*follow*) vemos los mensajes según llegan, como en una película. Lo probamos con nuestra copia. En una terminal:

```bash
journalctl -u copia-empresa -f
```

Y en otra terminal (por ejemplo, otra conexión `ssh`):

```bash
sudo systemctl start copia-empresa.service
```

!!!success "Resultado esperado"

    En la primera terminal aparecen, en directo, los mensajes de la copia. Salimos con `Ctrl+C`.

### Otros registros: `/var/log`

Algunos programas siguen escribiendo, además, sus propios ficheros en `/var/log`. El que más nos interesa es el de Samba:

```bash
sudo ls /var/log/samba/
sudo tail -n 20 /var/log/samba/log.smbd
sudo tail -n 20 /var/log/samba/log.winbindd
```

---

## Fase 2. El espacio que ocupan los registros

Los registros crecen todos los días. Comprobamos cuánto ocupan y si se conservan tras reiniciar:

```bash
journalctl --disk-usage
ls -ld /var/log/journal
journalctl --list-boots --no-pager
```

!!!success "Resultado esperado"

    - `--disk-usage` muestra lo que ocupan los registros (normalmente decenas o pocos cientos de MB).
    - Existe la carpeta `/var/log/journal`: los registros se guardan en disco y **se conservan tras reiniciar**.
    - `--list-boots` muestra varios arranques (los de los apartados anteriores).

<!-- VERIFICAR (profesor): que en Ubuntu Server 26.04 existe /var/log/journal por defecto (registro persistente) -->

Para evitar que los registros llenen el disco, limitamos su tamaño. Como hicimos con la hora en el apartado del dominio, no tocamos el fichero principal: creamos un fichero de configuración aparte:

```bash
sudo mkdir -p /etc/systemd/journald.conf.d
printf "[Journal]\nSystemMaxUse=500M\n" | sudo tee /etc/systemd/journald.conf.d/tamano.conf
sudo systemctl restart systemd-journald
```

`SystemMaxUse=500M`: los registros no ocuparán más de 500 MB. Cuando se llegue al límite, journald borrará los más antiguos.

También podemos limpiar a mano:

```bash
sudo journalctl --vacuum-time=2weeks   # borra los registros de más de 2 semanas
sudo journalctl --vacuum-size=200M     # deja como máximo 200 MB
```

---

## Fase 3. Monitorizar el servidor

Estos comandos nos dan una foto rápida del estado del servidor:

```bash
uptime
free -h
df -h -x tmpfs
sudo du -sh /srv/empresa/*
ss -tlnp
```

| Comando | Qué nos dice | En qué fijarnos |
|---------|--------------|-----------------|
| `uptime` | Cuánto tiempo lleva encendido y la **carga** media (últimos 1, 5 y 15 minutos) | Si la carga es mayor que el número de CPU de forma continuada, el servidor va saturado |
| `free -h` | Memoria RAM y de intercambio (*swap*) | La columna `available`: lo que queda libre de verdad. Si se usa mucho *swap*, falta memoria |
| `df -h -x tmpfs` | Espacio libre de cada sistema de archivos | Ninguno por encima del 90 %, sobre todo `/`, `/srv/empresa` y `/srv/datos` |
| `du -sh /srv/empresa/*` | Lo que ocupa cada carpeta de departamento | Qué departamento está llenando el volumen |
| `ss -tlnp` | Los puertos en los que escucha el servidor y qué programa | Samba debe escuchar en el puerto **445** y SSH en el **22** |

!!!success "Resultado esperado"

    En `ss -tlnp` aparecen líneas con `:445` (proceso `smbd`) y `:22` (proceso `sshd`).

**htop**: muestra en directo los procesos, la CPU y la memoria, como el Administrador de tareas de Windows.

```bash
htop
```

Con `F6` elegimos por qué columna ordenar (por ejemplo, `PERCENT_CPU` o `PERCENT_MEM`), con `F9` enviamos una señal a un proceso (para terminarlo) y con `q` salimos. Si no está instalado: `sudo apt install htop`.

!!!tip "Si `/srv/empresa` se queda sin espacio"

    Ya sabemos cómo resolverlo sin parar el servidor: ampliar `lv_empresa` con LVM (apartado de LVM).

---

## Fase 4. Resolver incidencias: la escalera de comprobaciones

Cuando un usuario dice *"no puedo entrar en la carpeta de gestión"*, el error más habitual es empezar a cambiar cosas al azar. Lo correcto es seguir siempre el mismo orden, de lo más básico a lo más concreto, y **no pasar al siguiente peldaño hasta que el anterior esté bien**:

| Peldaño | Pregunta | Comando |
|---------|----------|---------|
| 1 | ¿El servidor responde por la red? | `ping 192.168.100.10` desde el cliente |
| 2 | ¿El servicio está en marcha? | `systemctl status smbd winbind` |
| 3 | ¿Qué dicen los registros? | `journalctl -u smbd -u winbind -n 30` |
| 4 | ¿La configuración es correcta? | `testparm -s` |
| 5 | ¿El servicio escucha en su puerto? | `ss -tlnp` |
| 6 | ¿Hay espacio en disco? | `df -h` |
| 7 | ¿El usuario y los permisos son correctos? | `id jbroto`, `ls -l /srv/empresa/` |

Vamos a practicarla provocando dos averías.

### Avería 1: Winbind parado

Paramos Winbind, como si se hubiera caído:

```bash
sudo systemctl stop winbind
```

Desde Windows, cerramos sesión, entramos como `jbroto` e intentamos abrir `\\srvsergio-lnx\gestion`. Ahora, en el servidor, subimos la escalera:

```bash
systemctl status smbd winbind --no-pager
id jbroto
```

!!!success "Qué deberíamos encontrar"

    - `smbd` está `active (running)`, pero `winbind` está `inactive (dead)`.
    - `id jbroto` responde `no such user`: sin Winbind, el servidor no sabe quién es `jbroto`.

<!-- VERIFICAR (profesor): qué ve exactamente jbroto en Windows con winbind parado (petición de credenciales o error de acceso) -->

Lo solucionamos y comprobamos:

```bash
sudo systemctl start winbind
id jbroto
```

`jbroto` vuelve a poder entrar. En el registro queda constancia de la parada: `journalctl -u winbind -n 10 --no-pager`.

### Avería 2: un error en `smb.conf`

Hacemos una copia de la configuración y estropeamos una línea a propósito:

```bash
sudo cp /etc/samba/smb.conf /etc/samba/smb.conf.bueno
sudo sed -i 's/valid users = @gGestion/valid usres = @gGestion/' /etc/samba/smb.conf
sudo systemctl restart smbd
```

Subimos la escalera: el servicio está en marcha (peldaño 2), así que miramos la configuración (peldaño 4):

```bash
systemctl status smbd --no-pager
testparm -s > /dev/null
```

!!!success "Qué deberíamos encontrar"

    `smbd` sigue en marcha, pero `testparm` avisa de un parámetro desconocido: `Unknown parameter encountered: "valid usres"`.

!!!warning "Un error de configuración no siempre para el servicio"

    Samba ignora el parámetro que no entiende y arranca igualmente. En este caso, la línea `valid users` ha desaparecido de la sección `[gestion]`. Comprobad si ahora `mmompo`, que es del taller, puede entrar en `gestion`: es un fallo de **seguridad** que no se ve si solo miramos si el servicio está activo. Por eso hay que ejecutar `testparm` cada vez que tocamos `smb.conf`.

<!-- VERIFICAR (profesor): que con "valid usres" mmompo entra en gestion (el resultado depende también de los permisos 2770 de la carpeta: puede entrar en el recurso pero no ver el contenido) -->

Lo solucionamos restaurando la copia:

```bash
sudo cp /etc/samba/smb.conf.bueno /etc/samba/smb.conf
testparm -s > /dev/null
sudo systemctl restart smbd
```

---

## Qué copiar cuando pidáis ayuda

Si os quedáis atascados con una incidencia, ejecutad estos comandos y llevad el resultado al profesor, indicando **qué estabais haciendo** y **qué error aparece**:

```bash
hostname -f
uptime
df -h -x tmpfs
systemctl --failed --no-pager
systemctl status smbd winbind --no-pager
journalctl -p err -b --no-pager | tail -30
testparm -s 2>&1 | head -20
```

---

## Resumen de comandos

| Comando | Para qué |
|---------|----------|
| `journalctl -u servicio -n 30` | Últimos mensajes de un servicio |
| `journalctl -u servicio -f` | Seguir los mensajes en directo |
| `journalctl -b` / `-b -1` | Mensajes de este arranque / del anterior |
| `journalctl -p err -b` | Solo errores de este arranque |
| `journalctl --since "1 hour ago"` | Mensajes de la última hora |
| `journalctl --disk-usage` | Espacio que ocupan los registros |
| `journalctl --vacuum-time=2weeks` | Borrar registros antiguos |
| `systemctl status servicio` | Estado de un servicio |
| `systemctl --failed` | Servicios que han fallado |
| `uptime` | Tiempo encendido y carga |
| `free -h` | Memoria |
| `df -h` | Espacio en los discos |
| `du -sh carpeta/*` | Lo que ocupa cada subcarpeta |
| `htop` | Procesos en directo |
| `ss -tlnp` | Puertos en escucha |
