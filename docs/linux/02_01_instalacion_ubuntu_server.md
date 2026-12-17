---
title: Instalación de Ubuntu Server
description: Redes híbridas. Linux Server e integración básica con Windows. Instalación de Ubuntu Server 26.04 LTS en la red ISCASOX
---

## Instalación de Ubuntu Server

En el apartado anterior trabajamos con Ubuntu Desktop como equipo de usuario. Ahora vamos a montar un **servidor** Linux en nuestra red ISCASOX. Ubuntu Server no tiene entorno gráfico: todo lo haremos desde la terminal, primero en la propia consola de la máquina virtual y, a partir del siguiente apartado, por `ssh`.

!!!warning "Regla de oro de este apartado"

    Cada fase termina con una comprobación. Si el resultado no coincide con el que se indica, **parad** y resolvedlo antes de seguir. Un error en la instalación que dejemos pasar aparecerá más tarde (en la red, en Samba o en el dominio) y será mucho más difícil de localizar.

### Instantáneas de este apartado

| Instantánea | Cuándo se crea |
|-------------|----------------|
| `01-base-actualizada` | Al final de la Fase 4, con el servidor instalado, actualizado y comprobado |

### Datos de nuestro entorno

En estos apuntes usamos los datos del entorno del profesor. Sustituid `sergio` por vuestro nombre y `XXX` por el valor que corresponda en vuestro entorno:

| Dato | Valor en estos apuntes |
|------|------------------------|
| Nombre de la máquina virtual | `SRVXXX_Linux` |
| Nombre del servidor (hostname) | `srvsergio-lnx` (patrón `srvXXX-lnx`: minúsculas, sin guion bajo, **máximo 15 caracteres**) |
| Usuario administrador local | `sergio` (vuestro nombre en minúsculas) |
| Red | Red interna `red_departamentos`, `192.168.100.0/24` |
| Windows Server (controlador de dominio, DNS y puerta de enlace) | `192.168.100.1` |

!!!note "Por qué el nombre del servidor no lleva guion bajo"

    El nombre de la máquina virtual (`SRVXXX_Linux`) es solo una etiqueta de VirtualBox y puede llevar lo que queramos. El **hostname**, en cambio, es el nombre del equipo en la red: los nombres DNS solo admiten letras, números y guiones, y más adelante uniremos este servidor al dominio, donde el nombre de equipo no puede pasar de 15 caracteres. Por eso usamos `srvXXX-lnx` (en estos apuntes, `srvsergio-lnx`).

---

## Fase 1. Crear la máquina virtual

Creamos una nueva máquina virtual en VirtualBox con estos valores:

| Parámetro | Valor |
|-----------|-------|
| Nombre | `SRVXXX_Linux` |
| Tipo y versión | Linux / Ubuntu (64-bit) |
| Memoria RAM | 2048 MB (2 GB) |
| Procesadores | 2 CPUs |
| Disco duro | 25 GB (reservado dinámicamente) |
| Tarjeta de red (Adaptador 1) | Red interna `red_departamentos` |

Usamos una única tarjeta de red, conectada a la misma red interna que el Windows Server y los equipos de los departamentos. El Windows Server tiene salida a Internet y actúa como puerta de enlace, así que el servidor Linux saldrá a Internet a través de él.

Durante la instalación la tarjeta recibirá una IP automática (DHCP), igual que hicimos con Ubuntu Desktop. La IP fija la configuraremos en el apartado siguiente, con Netplan.

**Imagen ISO**: descargad la ISO de **Ubuntu Server 26.04 LTS** desde la [página oficial de descargas de Ubuntu Server](https://ubuntu.com/download/server). En la configuración de la máquina, sección **Almacenamiento**, añadid el archivo ISO como disco óptico.

!!!success "Resultado esperado"

    La máquina `SRVXXX_Linux` aparece en VirtualBox con el adaptador 1 en **Red interna** → `red_departamentos` y la ISO de Ubuntu Server 26.04 montada.

---

## Fase 2. Instalación paso a paso

Arrancamos la máquina virtual. Arrancará desde la ISO y aparecerá el instalador en modo texto. Nos movemos con las flechas y el tabulador, marcamos opciones con la barra espaciadora y confirmamos con Enter.

**Idioma**: seleccionamos **English**. Aunque esté en inglés, es más fácil buscar ayuda en Internet cuando los mensajes de error aparecen en este idioma.

Si el instalador ofrece actualizarse a una versión más reciente, elegimos **Continue without updating**, para que todos trabajemos con el mismo instalador.

**Teclado**: Layout **Spanish**, Variant **Spanish**. Pulsamos **Done**.

**Tipo de instalación**: dejamos **Ubuntu Server** (la opción por defecto, no la versión *minimized*). La casilla de búsqueda de controladores de terceros la dejamos sin marcar. Pulsamos **Done**.

**Red**: veremos la tarjeta `enp0s3` (o un nombre parecido) con una dirección obtenida por DHCP en la red `192.168.100.0/24`. No tocamos nada: la IP fija la pondremos después. Pulsamos **Done**.

!!!failure "Si la tarjeta no recibe dirección"

    Si aparece como desactivada o sin dirección, el instalador no podrá descargar nada. Comprobad que el Windows Server está encendido y que el adaptador de la máquina está en la red interna `red_departamentos` (escrita exactamente igual). Podéis seguir con la instalación, pero tendréis que resolverlo antes de la Fase 4.

**Proxy**: lo dejamos en blanco y pulsamos **Done**.

**Mirror de Ubuntu**: dejamos la dirección por defecto. El instalador comprueba que puede llegar a él; cuando termine la comprobación, pulsamos **Done**.

**Almacenamiento**: dejamos marcadas **Use an entire disk** y **Set up this disk as an LVM group**. Pulsamos **Done**.

El instalador muestra un resumen. Fijaos en el volumen `ubuntu-lv`, que se monta en `/`: no ocupa todo el disco de 25 GB, sino solo una parte, y el resto queda libre dentro del grupo de volúmenes. Es normal, y nos servirá para entender LVM más adelante. Pulsamos **Done** y confirmamos con **Continue**.

<figure markdown="span" align="center">
  ![](./imgs/server/instalador-almacenamiento.png){ width="80%" }
  <figcaption>Resumen del particionado con LVM</figcaption>
</figure>

**Perfil**: creamos el usuario administrador del servidor, que podrá usar `sudo`.

```
Your name: vuestro nombre
Your server's name: srvsergio-lnx
Pick a username: sergio
Choose a password: contraseña sencilla de recordar
Confirm your password: la misma contraseña
```

!!!warning "Máximo 15 caracteres en el nombre del servidor"

    Contad los caracteres antes de pulsar **Done**: `srvsergio-lnx` tiene 13. Si con vuestro nombre pasáis de 15, acortadlo (por ejemplo, `srvsergi-lnx` o vuestras iniciales). Comprobadlo vosotros: el nombre de equipo en Active Directory (nombre NetBIOS) admite como máximo 15 caracteres: un nombre más largo nos dará problemas cuando unamos el servidor al dominio.

!!!tip "Apuntad el usuario y la contraseña"

    Los necesitaréis constantemente: para iniciar sesión, para `sudo` y para conectaros por `ssh`.

**Ubuntu Pro**: si aparece la pantalla para activar Ubuntu Pro, elegimos **Skip for now** y pulsamos **Continue**.

**SSH**: marcamos con la barra espaciadora **Install OpenSSH server** y dejamos sin marcar la importación de claves. Pulsamos **Done**. Es imprescindible: en el siguiente apartado administraremos el servidor por `ssh`.

**Paquetes adicionales (snaps)**: no marcamos ninguno. Pulsamos **Done**.

**Instalación**: empieza la instalación y tarda varios minutos. Cuando termine aparecerá **Reboot Now**. Lo pulsamos; si nos pide retirar el medio de instalación, pulsamos Enter.

---

## Fase 3. Primer acceso y comprobación

Tras el reinicio aparece el inicio de sesión en modo texto, con el nombre del servidor delante de `login:`. Escribimos nuestro usuario y nuestra contraseña. La contraseña no se ve al escribir; es normal.

Si todo va bien, veremos el mensaje de bienvenida con la versión de Ubuntu y el **prompt**:

```
sergio@srvsergio-lnx:~$
```

El prompt nos da información importante:

- **sergio**: el usuario con el que estamos trabajando
- **srvsergio-lnx**: el nombre del servidor
- **~**: estamos en nuestra carpeta personal (`/home/sergio`)
- **$**: somos un usuario normal (no root). Si fuéramos root, aparecería `#`

Comprobamos que partimos de una base correcta:

```bash
lsb_release -d
hostname
ip -4 -br addr
ip route
ping -c 2 192.168.100.1
```

<figure markdown="span" align="center">
  ![](./imgs/server/comprobacion-base.png){ width="80%" }
  <figcaption>Comprobación del servidor recién instalado</figcaption>
</figure>

!!!success "Resultado esperado"

    - `lsb_release -d` indica Ubuntu 26.04 LTS.
    - `hostname` devuelve vuestro nombre de servidor (`srvsergio-lnx`).
    - La interfaz (`enp0s3` o similar) tiene una IP `192.168.100.x/24` obtenida por DHCP.
    - Existe una ruta `default via 192.168.100.1`.
    - El ping al Windows Server responde.

!!!failure "Si no coincide"

    - **Nombre incorrecto o con guion bajo**: no lo arregléis ahora; lo corregiremos en el apartado de Netplan con `hostnamectl`.
    - **Sin IP o sin ruta por defecto**: revisad el adaptador de VirtualBox (red interna `red_departamentos`) y que el Windows Server está encendido. Sin red no podréis hacer la Fase 4.
    - **Hay IP y ruta, pero el ping no responde**: comprobad que el Windows Server tiene la IP `192.168.100.1` en su tarjeta de la red interna.

El nombre de la interfaz (`enp0s3`, `ens33`, `eth0`...) depende del hardware virtual. Anotad el vuestro: lo usaremos al configurar Netplan.

### Comandos básicos para orientarnos

Antes de seguir, nos familiarizamos con la terminal.

**Ver en qué directorio estamos**:

```bash
pwd
```

Resultado: `/home/sergio`. Significa *Print Working Directory* y siempre nos dice dónde estamos en el árbol de directorios.

**Listar archivos del directorio actual**:

```bash
ls
```

Probablemente no veamos nada, porque la carpeta personal está recién creada.

**Listar archivos con detalles**:

```bash
ls -la
```

La opción `-l` muestra el formato largo (permisos, propietario, tamaño y fecha). La opción `-a` muestra también los archivos ocultos (los que empiezan por punto).

**Ver información del sistema**:

```bash
uname -a
```

Muestra información sobre el kernel: versión, arquitectura, nombre del equipo, etc.

---

## Fase 4. Actualizar el sistema

Actualizamos el servidor recién instalado para tener las últimas correcciones de seguridad:

```bash
sudo apt update
sudo apt upgrade -y
```

La primera vez que usamos `sudo` nos pide nuestra contraseña. `apt update` actualiza la lista de paquetes disponibles y `apt upgrade` instala las actualizaciones; el parámetro `-y` responde automáticamente que sí a las confirmaciones. Puede tardar varios minutos.

!!!success "Resultado esperado"

    `apt update` termina sin errores y `apt upgrade` instala las actualizaciones (o indica que no hay ninguna pendiente).

!!!failure "Si `apt update` no puede descargar"

    Si aparecen errores del tipo `Temporary failure resolving` o `Could not connect`, el servidor no llega a Internet. Comprobad en el Windows Server que el DNS tiene configurado el **reenviador** y que el servidor da salida a Internet a la red `red_departamentos`, igual que hicimos con Ubuntu Desktop. No sigáis hasta que funcione.

Si al terminar se indica que hace falta reiniciar (por ejemplo, porque se ha actualizado el kernel), reiniciamos:

```bash
sudo reboot
```

### Instantánea

Con el servidor instalado, actualizado y comprobado, apagamos la máquina (`sudo poweroff`) y creamos la instantánea:

1. En VirtualBox, **Máquina → Tomar instantánea**
2. Nombre: `01-base-actualizada`
3. Descripción (opcional): `Ubuntu Server 26.04 instalado y actualizado, red DHCP OK`

A partir de aquí, si algo se rompe en los siguientes apartados, podremos volver a este punto sin repetir la instalación.

---

## Qué es sudo

En Linux, las tareas de administración requieren permisos de **root** (el superusuario, equivalente al Administrador en Windows).

Por seguridad, no trabajamos directamente como root. En su lugar, escribimos `sudo` (*SuperUser DO*) delante de los comandos que necesitan permisos elevados.

Cuando usamos `sudo`, el sistema:

1. Nos pide la contraseña de nuestro usuario
2. Comprueba que nuestro usuario tiene permiso para usar `sudo`
3. Ejecuta el comando con privilegios de root
4. Registra la acción en los registros del sistema

Después de introducir la contraseña, durante unos minutos no vuelve a pedirla en esa misma terminal.
