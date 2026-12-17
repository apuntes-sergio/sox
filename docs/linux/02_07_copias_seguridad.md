---
title: Copias de seguridad de los recursos compartidos
description: Redes híbridas. Linux Server e integración básica con Windows. Copias de seguridad con rsync y tar de los datos de ISCASOX
---

## Copias de seguridad de los recursos compartidos

Nuestro servidor ya guarda los documentos de los departamentos de ISCASOX en `/srv/empresa`. Ahora tenemos que protegerlos: un borrado por error, un archivo dañado o un disco que falla pueden hacer perder el trabajo de días.

En este apartado vamos a hacer **copias de seguridad** de `/srv/empresa` en el **disco de datos** que añadimos en el apartado de almacenamiento (`/srv/datos`). Es otro disco físico distinto de los del volumen LVM, así que si falla un disco de `vg_datos` la copia sigue a salvo.

### Qué vamos a hacer

| Fase | Qué hacemos | Herramienta |
|------|-------------|-------------|
| 1 | Preparar la carpeta de las copias | `mkdir`, `chmod` |
| 2 | Copia **espejo**: una réplica exacta y actualizada de `/srv/empresa` | `rsync` |
| 3 | **Restaurar** un archivo borrado desde el espejo | `rsync` |
| 4 | Copia **histórica**: un archivo comprimido con la fecha de cada día | `tar` |
| 5 | Juntarlo todo en un **script** que podamos programar | `bash` |

En el apartado siguiente programaremos ese script para que se ejecute solo cada noche.

!!!note "Espejo e histórico: por qué hacemos las dos"

    | | Espejo (`rsync`) | Histórico (`tar`) |
    |-|------------------|-------------------|
    | Qué guarda | El estado de **ayer** | Un archivo por día, de **varios días** |
    | Ventaja | Rápido: solo copia lo que ha cambiado. Restaurar es copiar | Podemos recuperar cómo estaba un archivo hace varios días |
    | Inconveniente | Si un archivo se borra o se estropea y no nos damos cuenta, en la siguiente copia también desaparece del espejo | Ocupa más y tarda más en hacerse |

    Con las dos, cubrimos el caso más habitual (*"he borrado el documento esta mañana"*) y el más grave (*"el archivo lleva días estropeado"*).

!!!warning "Esto no es una estrategia completa"

    Una buena práctica es la regla **3-2-1**: 3 copias de los datos, en 2 soportes distintos, con 1 fuera de la empresa. Nuestra copia está en el **mismo servidor**: si se estropea el servidor entero, perdemos los datos y la copia. En una empresa real, además, enviaríamos una copia a otro equipo o a la nube. Para el laboratorio, con otro disco nos basta.

### Instantáneas de este apartado

| Instantánea | Cuándo se crea |
|-------------|----------------|
| `07-en-dominio` | Al terminar el apartado de Active Directory (punto de partida) |
| `08-copias` | Al final de la Fase 5, con el script de copia probado |

---

## Fase 1. Preparar la carpeta de las copias

Comprobamos que los dos discos están montados:

```bash
df -h /srv/empresa /srv/datos
```

!!!success "Resultado esperado"

    `/srv/empresa` está en `/dev/mapper/vg_datos-lv_empresa` y `/srv/datos` en `/dev/sdb1` (o el nombre que tenga vuestro disco de datos). Son **dispositivos distintos**.

!!!failure "Si `/srv/datos` no está montado"

    Revisad la línea de `/etc/fstab` del apartado de almacenamiento. No sigáis: si el disco no está montado, la copia se guardaría en el disco del sistema.

Creamos la carpeta de las copias. Solo `root` podrá entrar: contiene los documentos de **todos** los departamentos.

```bash
sudo mkdir -p /srv/datos/copias/espejo /srv/datos/copias/historico
sudo chmod 700 /srv/datos/copias
ls -ld /srv/datos/copias
```

!!!success "Resultado esperado"

    `drwx------ ... root root ... /srv/datos/copias`

---

## Fase 2. Copia espejo con `rsync`

`rsync` copia carpetas y, si ya hay una copia anterior, **solo copia lo que ha cambiado**. Por eso es muy rápido a partir de la segunda vez.

Antes de copiar, lo probamos **en seco** (`-n`): muestra lo que haría sin hacer nada.

```bash
sudo rsync -aAXn --numeric-ids --delete --exclude=lost+found --itemize-changes \
  /srv/empresa/ /srv/datos/copias/espejo/
```

Si la lista tiene sentido (las carpetas `gestion`, `taller`, `comun` y sus archivos), lo ejecutamos de verdad, quitando la `n`:

```bash
sudo rsync -aAX --numeric-ids --delete --exclude=lost+found \
  /srv/empresa/ /srv/datos/copias/espejo/
```

!!!note "Qué significa cada opción"

    - `-a` (*archive*): copia carpetas completas conservando permisos, propietario, grupo y fechas.
    - `-A`: conserva las **ACL**.
    - `-X`: conserva los **atributos extendidos**, donde Samba guarda información de Windows.
    - `--numeric-ids`: conserva los números de usuario y grupo tal cual. Los usuarios y grupos de nuestros recursos son del dominio (vienen de Winbind), y así nos aseguramos de que la copia no depende de traducir los nombres.
    - `--delete`: si un archivo ya no está en el origen, lo borra también del espejo. Sin esta opción, el espejo iría acumulando archivos borrados.
    - `--exclude=lost+found`: no copia la carpeta especial del sistema de archivos.

!!!warning "Cuidado con la barra final"

    `/srv/empresa/` (con barra) copia el **contenido** de la carpeta. `/srv/empresa` (sin barra) copiaría la carpeta entera y dentro del espejo aparecería `espejo/empresa/...`. Con `--delete`, un error en el destino puede **borrar** datos: por eso hacemos siempre la prueba con `-n` primero.

Comprobamos que la copia es igual al original:

```bash
sudo ls -l /srv/empresa/ /srv/datos/copias/espejo/
sudo rsync -aAXn --numeric-ids --delete --exclude=lost+found --itemize-changes \
  /srv/empresa/ /srv/datos/copias/espejo/
```

!!!success "Resultado esperado"

    - Las dos carpetas tienen `comun`, `gestion` y `taller`, con los mismos grupos del dominio y los mismos permisos (`drwxrws---`).
    - La prueba en seco **no muestra nada**: no hay ninguna diferencia que copiar.

Ahora, desde Windows, como `jbroto`, creamos un documento en `\\srvsergio-lnx\gestion` (por ejemplo, `presupuesto.txt`). Volvemos a ejecutar `rsync` (sin `-n`) y comprobamos que solo se copia ese archivo:

```bash
sudo rsync -aAX --numeric-ids --delete --exclude=lost+found --itemize-changes \
  /srv/empresa/ /srv/datos/copias/espejo/
```

!!!success "Resultado esperado"

    `rsync` muestra solo una línea, la de `gestion/presupuesto.txt`.

---

## Fase 3. Restaurar un archivo desde el espejo

Simulamos el caso más habitual: un empleado borra un documento por error.

1. Desde Windows, como `jbroto`, **borramos** `presupuesto.txt` de `\\srvsergio-lnx\gestion`.
2. En el servidor, comprobamos que ya no está en el original, pero sí en el espejo:

    ```bash
    sudo ls -l /srv/empresa/gestion/ /srv/datos/copias/espejo/gestion/
    ```

3. Lo restauramos, conservando su propietario, grupo y permisos:

    ```bash
    sudo rsync -aAX --numeric-ids \
      /srv/datos/copias/espejo/gestion/presupuesto.txt /srv/empresa/gestion/
    ```

!!!success "Resultado esperado"

    `jbroto` vuelve a ver `presupuesto.txt` en `\\srvsergio-lnx\gestion` (pulsad F5 en el Explorador) y lo puede abrir.

!!!warning "Restaurad antes de la siguiente copia"

    Si el espejo se actualiza **después** del borrado, `--delete` también borrará el archivo del espejo. Para eso está la copia histórica de la Fase 4.

---

## Fase 4. Copia histórica con `tar`

`tar` empaqueta una carpeta completa en un único archivo y, con `-z`, lo comprime. Pondremos la fecha en el nombre para tener un archivo por día.

```bash
sudo tar -czf /srv/datos/copias/historico/empresa-$(date +%F).tar.gz \
  --acls --xattrs --exclude=lost+found -C /srv empresa
```

!!!note "Qué significa cada opción"

    - `-c` (*create*): crea un archivo nuevo.
    - `-z`: lo comprime con gzip.
    - `-f`: nombre del archivo que se crea.
    - `$(date +%F)`: la fecha de hoy en formato `AAAA-MM-DD`. Así el archivo se llama, por ejemplo, `empresa-2026-12-17.tar.gz`, y se ordenan solos por fecha.
    - `--acls --xattrs`: guarda también las ACL y los atributos extendidos.
    - `-C /srv empresa`: entra en `/srv` y guarda la carpeta `empresa`. Así, dentro del archivo, las rutas empiezan por `empresa/` y no por `/srv/empresa/`, y al restaurar no sobrescribimos nada sin querer.

Comprobamos el archivo y su contenido sin extraerlo (`-t`):

```bash
sudo ls -lh /srv/datos/copias/historico/
sudo tar -tzvf /srv/datos/copias/historico/empresa-$(date +%F).tar.gz | head
```

!!!success "Resultado esperado"

    Hay un archivo `empresa-AAAA-MM-DD.tar.gz` y su contenido empieza por `empresa/`, `empresa/gestion/`, etc.

**Restaurar desde la copia histórica.** Nunca extraemos directamente sobre `/srv/empresa`: lo hacemos en una carpeta temporal, comprobamos y copiamos solo lo que necesitamos:

```bash
sudo mkdir -p /tmp/restauracion
sudo tar -xzf /srv/datos/copias/historico/empresa-$(date +%F).tar.gz \
  --acls --xattrs --numeric-owner -C /tmp/restauracion empresa/gestion/presupuesto.txt
sudo ls -l /tmp/restauracion/empresa/gestion/
```

!!!success "Resultado esperado"

    Aparece `presupuesto.txt` con su propietario y grupo del dominio. Desde ahí lo podríamos copiar a `/srv/empresa/gestion/`. Al terminar, borramos la carpeta temporal: `sudo rm -r /tmp/restauracion`.

!!!tip "Más sobre tar y rsync"

    En el tema de *scripts* trabajaremos `tar` y `rsync` con más detalle: rotación de copias, exclusiones, copias remotas por `ssh`, etc.

---

## Fase 5. El script de copia

Juntamos las dos copias en un script. Lo guardamos en `/usr/local/sbin`, la carpeta para los programas de administración que instala el propio administrador:

```bash
sudo nano /usr/local/sbin/copia-empresa.sh
```

```bash
#!/bin/bash
# Copia de seguridad de los recursos de ISCASOX
# Espejo con rsync + histórico diario con tar (se guardan 7 días)

set -e   # si un comando falla, el script se detiene

ORIGEN="/srv/empresa"
DESTINO="/srv/datos/copias"
DIAS=7
FECHA=$(date +%F)

# Comprobamos que el disco de datos está montado
if ! mountpoint -q /srv/datos; then
    echo "ERROR: /srv/datos no está montado. No se hace la copia."
    exit 1
fi

echo "Inicio de la copia: $(date)"

# 1. Espejo
rsync -aAX --numeric-ids --delete --exclude=lost+found "$ORIGEN/" "$DESTINO/espejo/"
echo "Espejo actualizado"

# 2. Histórico del día
tar -czf "$DESTINO/historico/empresa-$FECHA.tar.gz" \
    --acls --xattrs --exclude=lost+found -C /srv empresa
echo "Histórico creado: empresa-$FECHA.tar.gz"

# 3. Borramos los históricos de más de $DIAS días
find "$DESTINO/historico" -name 'empresa-*.tar.gz' -mtime +$DIAS -print -delete

echo "Fin de la copia: $(date)"
```

!!!note "Por qué comprobamos que `/srv/datos` está montado"

    Si el disco de datos fallara y no se montara, `/srv/datos` sería una carpeta vacía del disco del sistema. Sin esta comprobación, el script copiaría allí todos los datos y podría **llenar el disco del sistema**. `mountpoint -q` devuelve error si la carpeta no es un punto de montaje.

Le damos permiso de ejecución y lo ejecutamos a mano:

```bash
sudo chmod 750 /usr/local/sbin/copia-empresa.sh
sudo /usr/local/sbin/copia-empresa.sh
```

!!!success "Resultado esperado"

    El script muestra `Inicio de la copia`, `Espejo actualizado`, `Histórico creado: empresa-AAAA-MM-DD.tar.gz` y `Fin de la copia`, sin errores.

!!!failure "Si no coincide"

    - `Permission denied`: falta el `chmod` o no lo habéis ejecutado con `sudo`.
    - `ERROR: /srv/datos no está montado`: revisad `df -h /srv/datos` (Fase 1).
    - `command not found` en una línea: revisad que la primera línea es exactamente `#!/bin/bash` y que no hay errores al copiar el script.

<!-- VERIFICAR (profesor): ejecutar el script dos veces el mismo día (debe sobrescribir el .tar.gz del día sin error) y comprobar que ls -l de espejo/gestion muestra los grupos del dominio -->

### Instantánea

Apagamos (`sudo poweroff`) y creamos la instantánea `08-copias`, con la descripción `Script de copia de /srv/empresa a /srv/datos probado`.
