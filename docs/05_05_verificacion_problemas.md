---
title: Verificación y resolución de problemas
description:  Gestión del dominio en Windows Server. Verificacion y resolución de problemas
---


## Herramientas de diagnóstico y resolución de problemas

Una vez configuradas las directivas de grupo, es fundamental saber cómo verificar su aplicación y solucionar problemas cuando no funcionan como se espera.

### Comandos esenciales de GPO

#### `gpupdate` - Forzar actualización de directivas

Por defecto, las directivas se actualizan automáticamente cada 90 minutos (con variación aleatoria de ±30 minutos) en equipos cliente, y cada 5 minutos en controladores de dominio. Para aplicar cambios inmediatamente:

**Sintaxis básica:**

```cmd
gpupdate [/target:{computer|user}] [/force] [/wait:segundos] [/logoff] [/boot]
```

**Parámetros más utilizados:**

| Parámetro | Descripción |
|-----------|-------------|
| `/target:computer` | Solo actualiza directivas de equipo |
| `/target:user` | Solo actualiza directivas de usuario |
| `/force` | Vuelve a aplicar todas las directivas (incluso las no modificadas) |
| `/wait:valor` | Tiempo de espera en segundos (-1 = esperar indefinidamente, 0 = no esperar) |
| `/logoff` | Cierra sesión si las directivas de usuario requieren procesamiento en primer plano |
| `/boot` | Reinicia si las directivas de equipo requieren procesamiento en primer plano |
| `/sync` | Hace que el **siguiente** arranque o inicio de sesión procese las directivas de forma síncrona (esperando a la red) |

**Ejemplos de uso:**

```cmd
# Actualizar todas las directivas (usuario y equipo)
gpupdate /force

# Actualizar solo directivas de usuario
gpupdate /target:user /force

# Actualizar y cerrar sesión si es necesario
gpupdate /force /logoff

# Actualizar y reiniciar si es necesario
gpupdate /force /boot
```

<figure markdown="span" align="center">
    ![](./imgs/directivas/gpupdate_force.png){ width="85%" }
    <figcaption>Ventana de CMD mostrando la ejecución de `gpupdate /force` con los mensajes de progreso y finalización exitosa.</figcaption>
</figure>

!!! tip "Cuándo usar /force"
    El parámetro `/force` es útil para:

    * Verificar que una GPO modificada se aplica correctamente
    * Solucionar problemas cuando parece que las directivas no se aplican
    * Después de mover un equipo/usuario a otra OU

    Ten en cuenta que, si se acaba de **añadir un usuario o equipo a un grupo** usado en el filtrado de seguridad, el cambio no se nota hasta que el usuario **vuelve a iniciar sesión** o el equipo **se reinicia** (la pertenencia a grupos se obtiene al autenticarse).

!!! info "Actualizar las directivas en remoto"
    Desde GPMC se puede forzar la actualización en **todos los equipos de una OU**: clic derecho sobre la OU → **"Actualización de directiva de grupo..."**. Requiere que los clientes tengan abierto el firewall para la administración remota. Desde PowerShell:

    ```powershell
    Invoke-GPUpdate -Computer "CLIENTE01" -Force
    ```


#### `gpresult` - Ver directivas aplicadas

Muestra información detallada sobre qué GPO se han aplicado a un usuario o equipo.

**Sintaxis básica:**

```cmd
gpresult [/scope:{user|computer}] [/user:nombre] [/v] [/z] [/h:archivo.html] [/r]
```

**Parámetros más utilizados:**

| Parámetro | Descripción |
|-----------|-------------|
| `/r` | Muestra resumen de datos RSoP (Conjunto resultante de directivas) |
| `/v` | Muestra información detallada (verbose) |
| `/z` | Muestra información super detallada (incluye todos los parámetros) |
| `/scope:user` | Solo muestra directivas de usuario |
| `/scope:computer` | Solo muestra directivas de equipo |
| `/h:archivo.html` | Genera informe HTML |
| `/user:dominio\usuario` | Consulta directivas de otro usuario que haya iniciado sesión en ese equipo (requiere permisos de administrador) |

**Ejemplos de uso:**

```cmd
# Resumen básico de directivas aplicadas
gpresult /r

# Información detallada de directivas de usuario
gpresult /scope:user /v

# Información super detallada en pantalla
gpresult /z

# Generar informe HTML completo
gpresult /h C:\informeGPO.html

# Ver directivas de otro usuario (como administrador)
gpresult /user:empresa\jperez /r
```

**Interpretación del resultado:**

El comando `gpresult /r` muestra:

```
INFORMACIÓN DEL EQUIPO
----------------------
    Nombre de equipo:                CLIENTE01
    Sitio de AD:                     Default-First-Site-Name

CONFIGURACIÓN DEL EQUIPO
------------------------
    Controlador de dominio:          DC01.empresa.local
    Directivas de grupo aplicadas:  
        Default Domain Policy
        SEC-Seguridad-Base
        CONFIG-Escritorio-Corporativo

    Las siguientes GPO no se aplicaron porque se filtraron:
        SOFT-Aplicaciones-Ventas
            Filtrado: No aplicado (vacío)

CONFIGURACIÓN DEL USUARIO
-------------------------
    Usuario:                         EMPRESA\jperez
    Directivas de grupo aplicadas:
        Default Domain Policy
        CONFIG-Usuarios-Marketing
```

!!! tip "**IMPORTANTE. Qué muestra `gpresult /r` según cómo se ejecute**"

    - **Desde un terminal normal (sin elevar)**: muestra solo las **directivas del usuario** que ejecuta el comando. La parte de equipo no aparece porque requiere permisos de administrador. Observar que en la siguiente imagen que se ha ejecutado el comando en un terminal y muestra las directivas del usuario

    <figure markdown="span" align="center">
        ![](./imgs/directivas/gpresult_usuario.png){ width="85%" }
        <figcaption>Ventana de CMD mostrando la ejecución de `gpupdate /force` con los mensajes de progreso y finalización exitosa.</figcaption>
    </figure>

    - **Desde un terminal como administrador (elevado)**: muestra las **directivas de equipo** y, además, las de usuario **de la cuenta con la que se ha elevado** (normalmente el administrador), **no** las del usuario que tenía la sesión abierta. Observar que en la siguiente imagen el comando se ha ejecutado en un terminal como ***Administrador*** y por lo tanto muestra directivas de equipo

    <figure markdown="span" align="center">
        ![](./imgs/directivas/gpresult_equipo.png){ width="85%" }
        <figcaption>Ventana de CMD mostrando la ejecución de `gpupdate /force` con los mensajes de progreso y finalización exitosa.</figcaption>
    </figure>

!!! info "Interpretar GPO no aplicadas"
    Si una GPO aparece en "no se aplicaron", verifica:

    * **Filtrado de seguridad**: El usuario/equipo no tiene permisos
    * **Filtro WMI**: No cumple las condiciones WMI
    * **Vínculo deshabilitado**: El vínculo de la GPO está desactivado
    * **GPO vacía**: No tiene configuraciones definidas
    * **Acceso denegado / inaccesible**: el equipo no tiene permiso de **Lectura** sobre la GPO (ver *MS16-072* en *Filtrado de seguridad*)


#### Generar informes HTML detallados

Los informes HTML son ideales para documentación y análisis exhaustivo:

```cmd
# Informe completo del usuario actual
gpresult /h C:\Informes\miGPO.html

# Informe de otro usuario (requiere privilegios de administrador)
gpresult /h C:\Informes\usuario_jperez.html /user:empresa\jperez
```

El informe HTML incluye:

* Resumen de configuración
* Lista detallada de todas las GPO aplicadas
* Configuraciones específicas de cada directiva
* GPO filtradas y razones
* Configuración de seguridad aplicada
* Scripts ejecutados
* Redirección de carpetas
* **Gráficos visuales** de la herencia de directivas


### Conjunto resultante de directivas (RSoP) desde GPMC

El **conjunto resultante de directivas** (*Resultant Set of Policy*, RSoP) es la configuración final que recibe un usuario en un equipo después de combinar todas las GPO. GPMC ofrece dos asistentes:

| Asistente | Qué hace | Cuándo usarlo |
|-----------|----------|---------------|
| **Resultados de directivas de grupo** | Consulta en remoto lo que **realmente se ha aplicado** a un usuario en un equipo (como un `gpresult /h` hecho desde el servidor) | Para diagnosticar un problema real. El usuario debe haber iniciado sesión al menos una vez en ese equipo |
| **Modelado de directivas de grupo** | **Simula** qué se aplicaría a un usuario/equipo en una OU, grupo o sitio, **sin aplicarlo** | Para planificar antes de hacer cambios (por ejemplo, antes de mover un usuario de OU) |

**Resultados de directivas de grupo:**

1. En GPMC, clic derecho en **"Resultados de directivas de grupo"** → **"Asistente para resultados de directivas de grupo..."**
2. Elegir el **equipo** y después el **usuario**
3. Ver el informe: pestañas *Resumen*, *Configuración* (con la **GPO ganadora** de cada directiva) y *Eventos de directiva*

**Modelado de directivas de grupo:**

1. Abrir la consola de directivas. GPMC
2. Clic derecho en **"Modelado de directiva de grupo"**
3. Seleccionar **"Asistente para el modelado de directiva de grupo..."**
4. Seguir el asistente:
    * Seleccionar controlador de dominio
    * Elegir usuario y equipo a simular
    * (Opcional) Configurar escenarios: vínculo lento, sitio específico
5. Ver resultados

Este método permite **simular** qué directivas se aplicarían en diferentes escenarios **sin aplicarlas realmente**.

!!! note "rsop.msc"
    La consola clásica `rsop.msc` todavía existe, pero **no muestra** algunas configuraciones modernas (por ejemplo, las Preferencias). Para diagnóstico es preferible `gpresult /h` o el asistente de *Resultados* de GPMC.

<figure markdown="span" align="center">
    ![](./imgs/directivas/modelado_directivas_grupo.png){ width="85%" }
    <figcaption>Modelado de directiva de grupos.</figcaption>
</figure>



## Solución de problemas comunes

### Problema 1: Las GPO no se aplican

**Síntomas:**

* Configuraciones esperadas no aparecen
* Scripts no se ejecutan
* Software no se instala

**Posibles causas y soluciones:**

| Causa | Verificación | Solución |
|-------|--------------|----------|
| **GPO no vinculada** | Verificar vínculos en GPMC | Vincular la GPO a la OU correcta |
| **Vínculo deshabilitado** | Verificar marca "Vínculo habilitado" | Habilitar el vínculo |
| **Filtrado de seguridad** | Ver "Filtrado de seguridad" en GPMC | Añadir el usuario/grupo con permisos Leer y Aplicar, y **Lectura** para *Equipos del dominio* |
| **Objeto en otra OU** | Ver en qué OU está la **cuenta** (de usuario o de equipo) | Las directivas de usuario siguen al usuario y las de equipo al equipo. Revisar si hace falta *loopback* |
| **Contraseñas en una OU** | La directiva de contraseñas está vinculada a una OU | Solo funciona vinculada al **dominio** (o con FGPP) |
| **Filtro WMI no cumplido** | Verificar consulta WMI | Corregir la consulta WMI o eliminarla |
| **Bloquear herencia** | Verificar OU con icono de bloqueo | Usar Exigido o vincular la GPO a la OU |
| **Orden de prioridad** | Ver "Herencia de directivas de grupo" | Ajustar el orden de vínculo |
| **Sección deshabilitada** | Ver "Estado de GPO" | Habilitar configuración de usuario/equipo |
| **Solo en primer plano** | Software o redirección que no se aplican | Reiniciar / cerrar sesión (a veces dos veces) |
| **No actualizada** | Ejecutar gpupdate | `gpupdate /force` en el cliente |

**Diagnóstico paso a paso:**

1. **Verificar con gpresult**: 
    ```cmd
    gpresult /r
    ```
    ¿Aparece la GPO en las aplicadas? Si no, revisar filtrado y vínculos.

2. **Verificar prioridad**:
    ```cmd
    gpresult /h informe.html
    ```
    Ver orden de aplicación y directiva ganadora.

3. **Comprobar eventos**:
    ```
    Visor de eventos → Registros de aplicaciones y servicios → Microsoft → Windows → GroupPolicy → Operational
    ```
    Buscar errores durante la aplicación de directivas.


### Problema 2: Conflicto entre GPO

**Síntomas:**

* Una configuración no tiene el valor esperado
* Comportamiento inconsistente

**Solución:**

1. Usar **RSoP** o **gpresult /z** para ver la "directiva ganadora"
2. Revisar el orden de aplicación (LSDOU)
3. Verificar Exigido y Bloquear herencia
4. Ajustar Link Order si es necesario
5. Considerar consolidar GPO para evitar conflictos

**Herramienta de precedencia:**

En GPMC, al seleccionar una OU, la pestaña **"Herencia de directivas de grupo"** muestra:

* Todas las GPO que afectan a esa OU
* Orden de precedencia (1 = máxima prioridad)
* Si están exigidas o bloqueadas


<figure markdown="span" align="center">
    ![](./imgs/directivas/herencia_directivas_grupo.png){ width="95%" }
    <figcaption>Directivas aplicadas a una Unidad Organizativa.</figcaption>
</figure>


### Problema 3: Procesamiento lento de GPO

**Síntomas:**

* Inicio de sesión muy lento
* El equipo tarda mucho en arrancar

**Causas comunes:**

* Demasiadas GPO aplicadas
* Filtros WMI complejos
* Scripts de inicio/sesión lentos
* Problemas de red/conectividad con el DC

**Soluciones:**

1. **Consolidar GPO**: Combinar varias GPO similares en una
2. **Deshabilitar secciones no usadas**: Si una GPO solo configura equipo, deshabilitar configuración de usuario
3. **Optimizar filtros WMI**: Simplificar consultas o eliminar si no son necesarias
4. **Revisar scripts**: Optimizar código, evitar esperas innecesarias
5. **No hacer esperar al usuario por los scripts**: revisar en `Configuración del equipo → Directivas → Plantillas administrativas → Sistema → Scripts` las opciones de ejecución síncrona/asíncrona de los scripts

**Registro de rendimiento:**

Los tiempos de procesamiento se registran en:
```
Visor de eventos → Aplicaciones y servicios → Microsoft → Windows → GroupPolicy → Operational
```

Eventos útiles:

| Event ID | Significado |
|----------|-------------|
| **4000 / 4001** | Inicio del procesamiento de directivas de equipo / usuario (arranque o inicio de sesión) |
| **4004 / 4005** | Inicio de un procesamiento manual o periódico de equipo / usuario |
| **5312** | Lista de GPO que se van a aplicar |
| **5313** | Lista de GPO filtradas (no aplicadas) y el motivo |
| **8000 / 8001** | Fin del procesamiento de equipo / usuario, **con el tiempo que ha tardado** |

Si un evento de error indica una extensión concreta (Seguridad, Scripts, Instalación de software...), la pestaña **Detalles** del evento indica qué ha fallado.



### Problema 4: GPO no se actualiza en el cliente

**Síntomas:**

* Cambios en la GPO no se reflejan
* `gpupdate /force` no soluciona el problema

**Soluciones:**

1. **Verificar replicación entre DC**:
    ```cmd
    repadmin /showrepl
    ```
    Asegurar que la GPO se replicó correctamente entre controladores de dominio.

2. **Verificar SYSVOL**:
    ```cmd
    # Verificar que la carpeta de la GPO existe
    dir \\dominio.local\SYSVOL\dominio.local\Policies\{GUID}
    ```

3. **Forzar el procesamiento síncrono en el siguiente arranque**:
    ```cmd
    # Ejecutar como administrador; después reiniciar
    gpupdate /force /sync
    ```

4. **Eliminar la caché local de directivas** (último recurso):
    ```cmd
    :: Ejecutar como administrador. El servicio gpsvc NO se puede detener: no hace falta
    rd /s /q "%windir%\System32\GroupPolicy"
    rd /s /q "%windir%\System32\GroupPolicyUsers"
    gpupdate /force
    :: Reiniciar el equipo después
    ```

!!! danger "Precaución"
    La carpeta `System32\GroupPolicy` contiene también la **directiva de grupo local** del equipo (la que se edita con `gpedit.msc`): al borrarla se pierde cualquier configuración local. Las directivas del dominio se vuelven a descargar en el siguiente `gpupdate`. Solo úsalo cuando otras soluciones fallen.



### Problema 5: Error "No se pudo acceder al recurso de red"

**Síntomas:**

* GPO que instala software falla
* Redirección de carpetas no funciona
* Scripts no se ejecutan

**Causas:**

* Ruta UNC incorrecta
* Permisos insuficientes en el recurso compartido
* Problemas de resolución DNS
* Firewall bloqueando acceso

**Soluciones:**

1. **Verificar accesibilidad del recurso**:
    ```cmd
    # Desde el equipo afectado
    dir \\servidor\compartido
    ```

2. **Verificar permisos**:
    * Compartido: "Usuarios autenticados" o "Equipos del dominio" con al menos Lectura
    * NTFS: Permisos adecuados según el recurso

3. **Verificar DNS**:
    ```cmd
    nslookup servidor.dominio.local
    ping servidor.dominio.local
    ```

4. **Revisar firewall**: Asegurar que los puertos SMB (445) estén abiertos

