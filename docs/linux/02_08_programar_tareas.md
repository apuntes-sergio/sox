---
title: Programar tareas automáticas
description: Redes híbridas. Linux Server e integración básica con Windows. Programar la copia de seguridad con temporizadores de systemd y con cron
---

## Programar tareas automáticas

En el apartado anterior creamos el script `/usr/local/sbin/copia-empresa.sh`, que hace la copia de seguridad de los recursos de ISCASOX. Una copia que depende de que alguien se acuerde de ejecutarla no es una copia fiable: ahora vamos a hacer que se ejecute **sola, todas las noches a las 2:00**.

En Linux hay dos formas de programar tareas:

| | **cron** | **Temporizadores de systemd** (*timers*) |
|-|----------|------------------------------------------|
| Antigüedad | El sistema clásico de Unix, de los años 70 | El sistema moderno, incluido en todas las distribuciones actuales |
| Cómo se configura | Una línea en un fichero `crontab` | Dos ficheros: un **servicio** (qué se ejecuta) y un **temporizador** (cuándo) |
| Dónde vemos el resultado | Donde lo mandemos nosotros (un fichero de log) | Automáticamente en el registro del sistema (`journalctl`) |
| Si el servidor estaba apagado a la hora prevista | La tarea no se ejecuta | Con `Persistent=true`, se ejecuta al arrancar |

Usaremos un **temporizador de systemd** para la copia, porque nos deja el resultado en el registro y no se salta ninguna copia si el servidor estaba apagado. Después veremos **cron**, porque lo encontraréis en muchísimos servidores y documentación.

!!!note "Equivalente en Windows"

    Es lo mismo que el **Programador de tareas** de Windows: un desencadenador (cuándo) y una acción (qué).

### Instantáneas de este apartado

| Instantánea | Cuándo se crea |
|-------------|----------------|
| `08-copias` | Al terminar el apartado anterior (punto de partida) |
| `09-copia-programada` | Al final de la Fase 4, con el temporizador activo |

---

## Fase 1. El servicio: qué se ejecuta

Un **servicio** de systemd describe un programa que systemd sabe arrancar. Creamos uno para nuestro script:

```bash
sudo nano /etc/systemd/system/copia-empresa.service
```

```ini
[Unit]
Description=Copia de seguridad de /srv/empresa
RequiresMountsFor=/srv/empresa /srv/datos

[Service]
Type=oneshot
ExecStart=/usr/local/sbin/copia-empresa.sh
```

!!!note "Qué significa cada línea"

    - `Description`: el texto que veremos en `systemctl` y en los registros.
    - `RequiresMountsFor`: el servicio no se ejecuta hasta que estén montadas esas dos carpetas.
    - `Type=oneshot`: es una tarea que se ejecuta, termina y ya está (no un servicio que se queda en marcha, como `smbd`).
    - `ExecStart`: el programa que se ejecuta. Se ejecuta como `root`.

    Fijaos en que **no lleva sección `[Install]`**: no queremos que la copia se lance al arrancar el servidor, sino solo cuando lo diga el temporizador.

Le decimos a systemd que lea el fichero nuevo y lanzamos el servicio a mano para probarlo:

```bash
sudo systemctl daemon-reload
sudo systemctl start copia-empresa.service
systemctl status copia-empresa.service --no-pager
journalctl -u copia-empresa.service -n 20 --no-pager
```

!!!success "Resultado esperado"

    - `systemctl start` tarda unos segundos (lo que dura la copia) y vuelve sin errores.
    - `status` muestra `Active: inactive (dead)` y una línea con `status=0/SUCCESS`: el servicio se ejecutó, terminó bien y ya no está en marcha.
    - `journalctl` muestra los mensajes del script: `Inicio de la copia`, `Espejo actualizado`, etc.

!!!failure "Si no coincide"

    - `status` muestra `failed`: leed los mensajes de `journalctl`. Son los mismos errores que veríamos al ejecutar el script a mano (apartado anterior, Fase 5).
    - `Unit copia-empresa.service not found`: el fichero tiene otro nombre o no habéis hecho `daemon-reload`.

---

## Fase 2. El temporizador: cuándo se ejecuta

El temporizador tiene **el mismo nombre** que el servicio, pero acabado en `.timer`. Así systemd sabe qué servicio debe lanzar.

```bash
sudo nano /etc/systemd/system/copia-empresa.timer
```

```ini
[Unit]
Description=Copia de seguridad diaria de /srv/empresa

[Timer]
OnCalendar=*-*-* 02:00:00
Persistent=true

[Install]
WantedBy=timers.target
```

!!!note "Qué significa cada línea"

    - `OnCalendar=*-*-* 02:00:00`: cualquier año, mes y día, a las 2:00:00.
    - `Persistent=true`: si el servidor estaba apagado a las 2:00, la copia se hará en cuanto arranque.
    - `WantedBy=timers.target`: el temporizador se activa en cada arranque del servidor (cuando lo habilitemos).

!!!warning "Una sola línea `OnCalendar`"

    Si ponemos varias líneas `OnCalendar`, **se suman**: la tarea se ejecutará en todas esas horas. Por ejemplo, `OnCalendar=daily` y `OnCalendar=*-*-* 02:00:00` juntas harían **dos copias** al día (a las 0:00 y a las 2:00).

Antes de activarlo, comprobamos que systemd entiende la expresión y cuándo será la próxima ejecución:

```bash
systemd-analyze calendar "*-*-* 02:00:00"
```

Activamos el temporizador (`enable` para que se active en cada arranque y `--now` para que se active ya):

```bash
sudo systemctl daemon-reload
sudo systemctl enable --now copia-empresa.timer
systemctl list-timers copia-empresa.timer --no-pager
```

!!!success "Resultado esperado"

    `list-timers` muestra una línea con `copia-empresa.timer`, la próxima ejecución (columna `NEXT`) a las **02:00** y el servicio que activará (`copia-empresa.service`).

!!!failure "Si no aparece"

    Revisad que el fichero se llama exactamente `copia-empresa.timer` y repetid `daemon-reload` y `enable --now`.

---

## Fase 3. Comprobar que funciona sin esperar a las 2:00

Para no esperar hasta la noche, cambiamos un momento el temporizador para que se ejecute **cada 2 minutos**. Usamos `systemctl edit`, que crea un fichero de cambios aparte sin tocar el original:

```bash
sudo systemctl edit copia-empresa.timer
```

En el editor, en la zona indicada entre los comentarios, escribimos:

```ini
[Timer]
OnCalendar=
OnCalendar=*:0/2
```

La primera línea, `OnCalendar=` vacía, **borra** la hora original; la segunda pone la nueva (cada 2 minutos). Guardamos y salimos, y reiniciamos el temporizador:

```bash
sudo systemctl restart copia-empresa.timer
systemctl list-timers copia-empresa.timer --no-pager
```

Esperamos a que pase la hora de la columna `NEXT` y miramos el registro:

```bash
journalctl -u copia-empresa.service --since "10 min ago" --no-pager
```

!!!success "Resultado esperado"

    Aparecen los mensajes de una o varias copias recientes, cada una con `Inicio de la copia` y `Fin de la copia`.

Ahora **quitamos el cambio** para volver a la copia diaria:

```bash
sudo systemctl revert copia-empresa.timer
sudo systemctl restart copia-empresa.timer
systemctl list-timers copia-empresa.timer --no-pager
```

!!!success "Resultado esperado"

    La próxima ejecución vuelve a ser a las **02:00**.

!!!warning "No os olvidéis de quitar el cambio"

    Con una copia cada 2 minutos, en un servidor real estaríamos cargando el disco constantemente. Comprobad siempre `list-timers` al terminar.

---

## Fase 4. Comprobar el temporizador tras un reinicio

```bash
sudo reboot
```

Tras el reinicio:

```bash
systemctl list-timers copia-empresa.timer --no-pager
```

!!!success "Resultado esperado"

    El temporizador sigue activo, con la próxima ejecución a las 02:00.

<!-- VERIFICAR (profesor): con Persistent=true, si la VM estaba apagada a las 02:00, la copia se lanza al arrancar (journalctl -u copia-empresa -b) -->

### Instantánea

Apagamos (`sudo poweroff`) y creamos la instantánea `09-copia-programada`.

---

## cron: la forma clásica

Aunque nosotros usemos un temporizador para la copia, **cron** sigue presente en casi todos los servidores Linux y en mucha documentación, así que debemos saber leerlo y usarlo.

### La sintaxis de cron

Cada tarea es una línea con **cinco campos de tiempo** y después el comando:

```
┌───────────── minuto (0-59)
│ ┌─────────── hora (0-23)
│ │ ┌───────── día del mes (1-31)
│ │ │ ┌─────── mes (1-12)
│ │ │ │ ┌───── día de la semana (0-7, 0 y 7 son domingo)
│ │ │ │ │
* * * * *  comando
```

Un `*` significa «cualquiera». Algunos ejemplos:

| Línea | Cuándo se ejecuta |
|-------|-------------------|
| `0 2 * * *` | Todos los días a las 2:00 |
| `30 3 * * *` | Todos los días a las 3:30 |
| `0 * * * *` | Cada hora en punto |
| `*/15 * * * *` | Cada 15 minutos |
| `0 8 * * 1-5` | De lunes a viernes a las 8:00 |
| `0 0 1 * *` | El día 1 de cada mes a las 0:00 |
| `30 18 * * 1,3,5` | Lunes, miércoles y viernes a las 18:30 |

!!!tip "Comprobar una expresión"

    En la web [crontab.guru](https://crontab.guru) podemos escribir una expresión y nos dice en lenguaje normal cuándo se ejecutará.

### Dónde se escriben las tareas

- **Tareas de un usuario**: con `crontab -e` editamos las tareas del usuario actual; con `sudo crontab -e`, las de `root`. `crontab -l` las lista.
- **Tareas del sistema**: ficheros en `/etc/cron.d/`. Estos llevan un campo más, el **usuario** que ejecuta el comando, entre la hora y el comando.

### Práctica con cron

Programamos una tarea sencilla que cada minuto escriba la fecha en un fichero, para ver cron en acción:

```bash
sudo nano /etc/cron.d/prueba-cron
```

```
# Prueba de cron: cada minuto, como root, añade la fecha al fichero
* * * * * root date >> /tmp/prueba-cron.txt
```

!!!warning "Línea en blanco al final"

    Los ficheros de `/etc/cron.d/` deben terminar con un salto de línea. Pulsad Enter después de la última línea antes de guardar.

Esperamos dos o tres minutos y comprobamos:

```bash
cat /tmp/prueba-cron.txt
journalctl -u cron --since "5 min ago" --no-pager
```

!!!success "Resultado esperado"

    `/tmp/prueba-cron.txt` tiene una línea con la fecha por cada minuto que ha pasado, y en el registro de `cron` aparecen las ejecuciones (`CMD (date >> /tmp/prueba-cron.txt)`).

Al terminar, **borramos la tarea** y el fichero de prueba:

```bash
sudo rm /etc/cron.d/prueba-cron /tmp/prueba-cron.txt
```

!!!note "Nuestra copia con cron"

    Si en lugar del temporizador quisiéramos usar cron para la copia, bastaría este fichero `/etc/cron.d/copia-empresa`:

    ```
    0 2 * * * root /usr/local/sbin/copia-empresa.sh >> /var/log/copia-empresa.log 2>&1
    ```

    Fijaos en que tenemos que redirigir nosotros la salida a un fichero de log (`>> ... 2>&1`), cosa que con el temporizador hace systemd por nosotros. **No uséis las dos formas a la vez**: la copia se haría dos veces.

!!!failure "Si una tarea de cron no se ejecuta"

    - Comprobad que el servicio está activo: `systemctl status cron`.
    - Cron ejecuta los comandos con un `PATH` muy reducido: usad siempre **rutas completas** (`/usr/local/sbin/copia-empresa.sh`, no `copia-empresa.sh`).
    - Probad el comando a mano, tal cual está en la línea, antes de programarlo.
