---
title: Configuración de red estática con Netplan
description: Redes híbridas. Linux Server e integración básica con Windows. IP fija con Netplan y acceso por ssh
---

## Configuración de red estática con Netplan

### Por qué configuración estática

Cuando instalamos Ubuntu Server, la tarjeta de red se configura automáticamente mediante DHCP si hay un servidor DHCP disponible, o queda sin configurar si no lo hay.

Para un servidor, es imprescindible que la dirección IP sea **fija** (estática). No puede cambiar cada vez que se reinicia el sistema. Imaginad si cada vez que el servidor se reinicia su IP cambia: los clientes no sabrían dónde encontrarlo, las configuraciones de red fallarían y todo dejaría de funcionar.

### Netplan: el gestor de red de Ubuntu

Ubuntu Server usa **Netplan** para configurar la red. Netplan es un sistema que:

- Lee archivos de configuración en formato YAML
- Genera la configuración para el gestor de red subyacente (en Ubuntu Server, `systemd-networkd`)
- Aplica los cambios de forma consistente

Los archivos de configuración de Netplan están en el directorio `/etc/netplan/`.

!!!warning "Regla de oro de este apartado"

    Cada fase termina con una comprobación. Si el resultado no coincide con el que se indica, **parad** y resolvedlo antes de seguir. Un error de red que dejemos pasar hará fallar después Samba y la unión al dominio, y será mucho más difícil de localizar.

### Instantáneas de este apartado

| Instantánea | Cuándo se crea |
|-------------|----------------|
| `01-base-actualizada` | Al terminar el apartado anterior (servidor instalado y actualizado) |
| `02-red-fija` | Al final de la Fase 4, con la IP fija, el DNS y el nombre del servidor comprobados |

### Datos de nuestro entorno

| Dato | Valor en estos apuntes |
|------|------------------------|
| Servidor Linux | `srvsergio-lnx` (patrón `srvXXX-lnx`) |
| Usuario | `sergio` |
| Interfaz de la red interna | `enp0s3` (comprobad el nombre en la Fase 1) |
| IP fija del servidor Linux | `192.168.100.10/24` |
| Puerta de enlace y **único** DNS | `192.168.100.1` (Windows Server) |
| Dominio DNS | `domxxx.local` |

!!!note "Un único DNS: el del Windows Server"

    El servidor Linux usará **solo** el DNS del Windows Server, igual que el equipo Ubuntu Desktop. No añadimos un DNS externo (`8.8.8.8`, `1.1.1.1`...) como secundario: el Windows Server ya resuelve los nombres de Internet gracias a su **reenviador**, y cuando unamos el servidor al dominio necesitaremos que todas las consultas vayan al controlador de dominio.

---

## Fase 1. Ver la configuración actual

Comprobamos el nombre de nuestra interfaz y la IP que tiene ahora (la que recibió por DHCP durante la instalación):

```bash
ip -4 -br addr
```

Anotad el nombre de la interfaz que tiene la IP `192.168.100.x` (normalmente `enp0s3`). Lo usaremos en el fichero de configuración.

Veamos qué ficheros hay en la carpeta de Netplan:

```bash
ls -l /etc/netplan/
```

<!-- VERIFICAR (profesor): nombre del fichero que crea el instalador de Ubuntu Server 26.04 en /etc/netplan/ (en 24.04 era 50-cloud-init.yaml). Ajustar el nombre en todo el apartado. -->
Normalmente encontraremos un único fichero creado por el instalador, `50-cloud-init.yaml`. Veamos su contenido:

```bash
sudo cat /etc/netplan/50-cloud-init.yaml
```

Veremos algo parecido a esto:

```yaml
network:
  version: 2
  ethernets:
    enp0s3:
      dhcp4: true
```

Esto significa que la interfaz está configurada para obtener la IP automáticamente mediante DHCP.

!!!warning "Cuidado si hay más de un fichero en `/etc/netplan/`"

    Si hay varios ficheros `.yaml` en `/etc/netplan/`, Netplan **los lee todos y mezcla sus configuraciones** (en orden alfabético, y los últimos sobrescriben a los primeros). Podríamos acabar con dos configuraciones distintas para la misma tarjeta.

    Por eso trabajaremos con **un único fichero**. Si hay más de uno, dejad solo el que vais a editar y cambiad el nombre de los demás para que no terminen en `.yaml`:

    ```bash
    sudo mv /etc/netplan/otro-fichero.yaml /etc/netplan/otro-fichero.yaml.bak
    ```

---

## Fase 2. Escribir la configuración de IP fija

Haremos una copia de seguridad del fichero original antes de tocarlo. La guardamos en nuestra carpeta personal, **fuera** de `/etc/netplan/`, para que Netplan no la lea:

```bash
sudo cp /etc/netplan/50-cloud-init.yaml ~/50-cloud-init.yaml.original
```

Para editar ficheros desde la terminal usaremos **nano**, el editor más sencillo (existen otros, como `vi` o `vim`, más potentes pero con una curva de aprendizaje mayor):

```bash
sudo nano /etc/netplan/50-cloud-init.yaml
```

En la parte inferior del editor veremos los atajos de teclado (el símbolo `^` representa la tecla Ctrl).

Borramos todo el contenido actual y escribimos la siguiente configuración, sustituyendo `enp0s3` por el nombre de vuestra interfaz si es distinto:

```yaml
network:
  version: 2
  renderer: networkd
  ethernets:
    enp0s3:
      dhcp4: false
      dhcp6: false
      addresses:
        - 192.168.100.10/24
      routes:
        - to: default
          via: 192.168.100.1
      nameservers:
        addresses:
          - 192.168.100.1
        search:
          - domxxx.local
```

**Explicación de la configuración**:

- `dhcp4: false` y `dhcp6: false`: desactivamos la configuración automática.
- `addresses`: la IP fija del servidor, con su máscara en formato `/24`.
- `routes`: la ruta por defecto (puerta de enlace) es el Windows Server.
- `nameservers` → `addresses`: el **único** DNS, el del Windows Server.
- `nameservers` → `search`: el dominio que se añade a los nombres cortos. Así podremos escribir `ping srvXXX` en lugar de `ping srvXXX.domxxx.local`.

!!!tip "Aspectos críticos de YAML"

    En YAML, la **sangría es fundamental**: indica qué elemento está dentro de cuál.

    - Se sangra con **espacios**, NUNCA con tabuladores.
    - Cada nivel son **2 espacios**.
    - Los dos puntos (`:`) después de cada clave son obligatorios.
    - Las listas se indican con un guion (`-`).

!!!warning "La IP fija no puede estar en el rango del DHCP"

    El Windows Server reparte direcciones por DHCP en la red `red_departamentos`. La IP fija que pongamos al servidor Linux tiene que estar **fuera del rango (ámbito) del DHCP**, o tarde o temprano el DHCP se la dará también a otro equipo. Comprobad el ámbito en la consola DHCP del Windows Server y, si `192.168.100.10` está dentro, elegid otra o cread una exclusión.

**Guardar el archivo en nano**:

1. Pulsamos `Ctrl + O` (de *Output*, salida)
2. Nos pregunta el nombre del archivo. Como no lo cambiamos, pulsamos `Enter`
3. Salimos del editor con `Ctrl + X`

Por último, dejamos el fichero legible solo por root. Netplan avisa si los permisos son más abiertos:

```bash
sudo chmod 600 /etc/netplan/50-cloud-init.yaml
```

---

## Fase 3. Aplicar y comprobar la red

Antes de aplicar la configuración definitivamente, Netplan nos permite probarla de forma segura:

```bash
sudo netplan try
```

Este comando aplica la configuración de forma temporal y nos pregunta si queremos mantenerla. Si no respondemos en 120 segundos, **revierte automáticamente** los cambios. Es una medida de seguridad fundamental para no quedarnos sin acceso a un servidor remoto.

<figure markdown="span" align="center">
  ![](./imgs/server/netplan_try.png){ width="80%" }
  <figcaption>Prueba de la configuración con netplan try</figcaption>
</figure>

Pulsamos Enter para aceptar definitivamente la nueva configuración.

También podríamos haber aplicado la configuración directamente, sin periodo de prueba, con `sudo netplan apply`.

!!!failure "Si `netplan try` muestra un error"

    Netplan no aplica nada si el fichero tiene errores. Los más habituales son:

    - Sangría incorrecta (tabuladores en vez de espacios, o un número distinto de espacios).
    - Nombre de interfaz que no coincide con el de `ip -4 -br addr`.
    - Faltan los dos puntos (`:`) después de una clave.
    - Guiones (`-`) mal colocados en las listas.

    El mensaje indica la línea y la columna del error. Volved a editar el fichero, corregidlo y repetid `sudo netplan try`.

Comprobamos la IP, la ruta y el DNS:

```bash
ip -4 -br addr
ip route
resolvectl dns
ping -c 2 192.168.100.1
ping -c 2 ubuntu.com
```
!!!success "Resultado esperado"

    - La interfaz tiene la IP `192.168.100.10/24`.
    - Existe una ruta `default via 192.168.100.1`.
    - `resolvectl dns` muestra **solo** `192.168.100.1` en la interfaz.
    - El ping al Windows Server responde.
    - El ping a `ubuntu.com` resuelve el nombre y responde.

!!!failure "Si no coincide"

    - **La IP sigue siendo la del DHCP**: revisad que `dhcp4: false` está bien escrito y que no hay otro fichero `.yaml` en `/etc/netplan/` (Fase 1).
    - **El ping al Windows Server no responde**: comprobad que la IP está en la red `192.168.100.0/24` y que el adaptador de VirtualBox sigue en la red interna `red_departamentos`.
    - **`ubuntu.com` no se resuelve** (`Temporary failure in name resolution`) pero el ping al servidor sí funciona: el problema está en el DNS del Windows Server. Comprobad que tiene configurado el **reenviador**. No añadáis un DNS externo en Linux para salir del paso.
    - **El nombre se resuelve pero no responde**: el Windows Server no está dando salida a Internet a la red interna. Revisad el enrutamiento y el NAT del servidor.

---

## Fase 4. Comprobar el nombre del servidor

El nombre del servidor (hostname) lo pusimos durante la instalación. Comprobamos que es correcto:

```bash
hostnamectl
cat /etc/hosts
```

!!!success "Resultado esperado"

    - `hostnamectl` muestra `Static hostname: srvsergio-lnx`.
    - En `/etc/hosts` hay una línea `127.0.1.1 srvsergio-lnx`.

!!!failure "Si el nombre no es correcto"

    Si el nombre tiene guion bajo, mayúsculas o pasa de 15 caracteres, lo cambiamos:

    ```bash
    sudo hostnamectl set-hostname srvsergio-lnx
    sudo nano /etc/hosts
    ```

    En `/etc/hosts`, corregid la línea que empieza por `127.0.1.1` para que quede así:

    ```
    127.0.1.1 srvsergio-lnx
    ```

    Reiniciad (`sudo reboot`) y comprobad que el prompt muestra el nuevo nombre: `sergio@srvsergio-lnx:~$`.

### Instantánea

Apagamos el servidor (`sudo poweroff`) y creamos la instantánea `02-red-fija`, con la descripción `IP fija 192.168.100.10, DNS único y hostname comprobados`.

---

## Acceso al servidor mediante `ssh`

Trabajar en la consola del servidor no es cómodo y, en una empresa, los servidores están en un CPD (Centro de Proceso de Datos), no en nuestra mesa. Por eso lo normal es administrar los servidores GNU/Linux de forma remota mediante `ssh`.

Vamos a simular este entorno:

- Configuraremos la máquina virtual para poder acceder a ella desde nuestro equipo anfitrión (*host*).
- Trabajaremos desde la terminal del anfitrión, lo que nos permitirá, entre otras cosas, **copiar y pegar**.

Para ello:

1. Añadiremos una segunda tarjeta de red a la máquina virtual
2. Le configuraremos una IP
3. Accederemos con `ssh`

### 1. Nueva tarjeta de red

Usaremos una red **solo anfitrión**, que nos permite acceder al servidor únicamente desde nuestro equipo anfitrión, sin interferir con el resto de equipos de la LAN del aula.

En VirtualBox vamos a **Archivo > Herramientas > Red** y, en la pestaña **Redes solo-anfitrión**, pulsamos **Crear**. Se creará en nuestro equipo una interfaz virtual para comunicarnos directamente con las máquinas virtuales.

Como norma general, la red creada es la **192.168.56.0/24** y nuestro anfitrión tendrá la IP **192.168.56.1**. Comprobad cuál se ha creado en vuestro caso.

<figure markdown="span" align="center">
  ![](./imgs/server/red_solo-anfitrion.png){ width="80%" }
  <figcaption>Redes solo-anfitrión en VirtualBox</figcaption>
</figure>

Con la máquina apagada, habilitamos el **Adaptador 2** y lo conectamos a la red **solo-anfitrión** que acabamos de crear.

<figure markdown="span" align="center">
  ![](./imgs/server/config_red_solo-anfitrion.png){ width="90%" }
  <figcaption>Adaptador 2 conectado a la red solo-anfitrión</figcaption>
</figure>

### 2. IP de la nueva tarjeta

Arrancamos el servidor y comprobamos las interfaces:

```bash
ip -br addr
```

<figure markdown="span" align="center">
  ![](./imgs/server/enp0s8_1.png){ width="70%" }
  <figcaption>Nueva tarjeta enp0s8 sin configurar</figcaption>
</figure>

Aparece una nueva tarjeta, `enp0s8`, sin dirección IP. Le asignamos una IP de la red solo-anfitrión. Editamos de nuevo el fichero de Netplan:

```bash
sudo nano /etc/netplan/50-cloud-init.yaml
```

y añadimos la nueva tarjeta dentro de `ethernets`, al mismo nivel que `enp0s3`:

```yaml
    enp0s8:
      dhcp4: false
      addresses:
        - 192.168.56.2/24
```

El fichero completo quedará así:

```yaml
network:
  version: 2
  renderer: networkd
  ethernets:
    enp0s3:
      dhcp4: false
      dhcp6: false
      addresses:
        - 192.168.100.10/24
      routes:
        - to: default
          via: 192.168.100.1
      nameservers:
        addresses:
          - 192.168.100.1
        search:
          - domxxx.local
    enp0s8:
      dhcp4: false
      addresses:
        - 192.168.56.2/24
```

!!!warning "Sin puerta de enlace ni DNS en `enp0s8`"

    La tarjeta solo-anfitrión **no lleva** `routes` ni `nameservers`. La salida a Internet y el DNS siguen siendo los del Windows Server, por `enp0s3`. Si pusiéramos una segunda ruta por defecto o un segundo DNS, el servidor podría intentar salir por la red equivocada.

Aplicamos con `sudo netplan try` y comprobamos:

```bash
ip -4 -br addr
ip route
```

<figure markdown="span" align="center">
  ![](./imgs/server/enp0s8_2.png){ width="80%" }
  <figcaption>Tarjeta solo-anfitrión configurada</figcaption>
</figure>

!!!success "Resultado esperado"

    - `enp0s8` tiene la IP `192.168.56.2/24`.
    - `enp0s3` mantiene `192.168.100.10/24`.
    - Sigue habiendo **una sola** ruta por defecto: `default via 192.168.100.1`.

### 3. Acceso por `ssh`

Desde nuestro equipo anfitrión abrimos una terminal (en Windows, PowerShell) y comprobamos que llegamos al servidor:

```bash
ping 192.168.56.2
```

<figure markdown="span" align="center">
  ![](./imgs/server/ping_host.png){ width="95%" }
  <figcaption>Comunicación entre el anfitrión y la máquina virtual</figcaption>
</figure>

Y ahora nos conectamos por `ssh`:

```bash
ssh sergio@192.168.56.2
```

Donde:

- `ssh` es el comando para conectarnos
- `sergio` es el usuario del Ubuntu Server (cambiadlo por el vuestro)
- `192.168.56.2` es la IP del Ubuntu Server en la red solo-anfitrión

La primera vez nos pregunta si confiamos en la huella (*fingerprint*) del servidor. Contestamos `yes`, introducimos la contraseña y ya estamos trabajando en el servidor desde la terminal del anfitrión.

<figure markdown="span" align="center">
  ![](./imgs/server/ssh_passwd.png){ width="85%" }
  <figcaption>Conexión ssh</figcaption>
</figure>

!!!success "Resultado esperado"

    El prompt de la terminal del anfitrión cambia a `sergio@srvsergio-lnx:~$`.

!!!failure "Si `ssh` no conecta"

    - **`Connection timed out`** o el ping no responde: revisad que el Adaptador 2 está en la red solo-anfitrión correcta y que la IP de `enp0s8` está en la misma red que la del anfitrión (`192.168.56.x`).
    - **`Connection refused`**: el servidor no acepta conexiones SSH. En el servidor, comprobad que está instalado con `apt list --installed openssh-server`. Si no aparece (no se marcó en la instalación), instaladlo con `sudo apt install openssh-server`.
    - **`Permission denied`**: usuario o contraseña incorrectos. Recordad que el usuario es el del servidor Linux, no el de Windows.
