---
title: Creación y ámbito de aplicación de GPO
description:  Gestión del dominio en Windows Server. Creación y ámbito de aplicación de GPO
---

## Herramientas de administración

### Group Policy Management Console (GPMC)

La **Consola de administración de directivas de grupo** (GPMC) es la herramienta principal para gestionar GPO en entornos Windows Server. Proporciona una interfaz gráfica centralizada para:

* Crear y editar directivas de grupo
* Vincular GPO a contenedores de Active Directory
* Analizar la aplicación de directivas
* Generar informes y realizar copias de seguridad

**Acceso a GPMC:**

* Desde el menú Inicio: `Herramientas administrativas → Administración de directivas de grupo`
* Ejecutar: `gpmc.msc`
* Desde el Administrador del servidor: `Herramientas → Administración de directivas de grupo`

<figure markdown="span" align="center">
    ![](./imgs/directivas/administrador_directivas_grupo.png){ width="90%" }
    <figcaption>Ventana principal de GPMC mostrando el árbol de navegación con el dominio, las OU y las GPO existentes.</figcaption>
</figure>

### Group Policy Editor

El **Editor de directivas de grupo** permite configurar los parámetros específicos dentro de una GPO. Se accede desde GPMC al hacer clic derecho sobre una GPO y seleccionar "Editar".

**Estructura del Editor:**

* **Configuración del equipo**: Políticas que afectan a los ordenadores
* **Configuración de usuario**: Políticas que afectan a los usuarios

Cada sección contiene:

* **Directivas** (*Policies*): se **imponen**. El usuario no puede cambiarlas (aparecen en gris) y, si el usuario o equipo deja de estar en el ámbito de la GPO, la configuración **se revierte**.
* **Preferencias** (*Preferences*): **escriben** un valor (unidad de red, impresora, acceso directo, clave de registro...) que **permanece** aunque la GPO deje de aplicarse. Por defecto se reaplican en cada actualización, pero el usuario puede modificarlas entre medias. Permiten **destino a nivel de elemento** (aplicar solo a un grupo, equipo, sistema operativo...).

!!! tip "Regla práctica"
    Si algo **debe cumplirse siempre** (seguridad, restricciones) → **Directiva**. Si es una **configuración inicial o de comodidad** (mapear unidades, impresoras, accesos directos) → **Preferencia**.

<figure markdown="span" align="center">
    ![](./imgs/directivas/editor_directiva_grupo.png){ width="70%" }
    <figcaption>Editor de directivas de grupo.</figcaption>
</figure>

## Creación de una nueva GPO

### Método 1: Crear GPO desde GPMC

**Pasos para crear una GPO:**

1. Abrir la **Consola de administración de directivas de grupo** (GPMC)
2. Navegar hasta el dominio o la OU donde se desea crear la GPO
3. Hacer clic derecho sobre **"Objetos de directiva de grupo"** (*Group Policy Objects*) en el panel izquierdo
4. Seleccionar **"Nuevo"** (*New*)
5. Introducir un **nombre descriptivo** para la GPO
6. (Opcional) Seleccionar una GPO de origen como plantilla
7. Hacer clic en **"Aceptar"**

!!! tip "Convenciones de nomenclatura"
    Utiliza nombres que describan claramente el propósito de la GPO:
    
    * `SEC-Restricciones-Usuarios-Invitados`
    * `SOFT-Instalacion-Office-Contabilidad`
    * `CONFIG-Escritorio-Departamento-IT`
    
    Puedes usar prefijos como SEC (seguridad), SOFT (software), CONFIG (configuración), etc.

<figure markdown="span" align="center">
    ![](./imgs/directivas/crear_directiva.png){ width="70%" }
    <figcaption>Nueva directiva de grupo.</figcaption>
</figure>

### Método 2: Crear y vincular directamente

También es posible crear una GPO y vincularla simultáneamente a una ubicación:

1. Hacer clic derecho sobre el **dominio o OU** deseada
2. Seleccionar **"Crear un GPO en este dominio y vincularlo aquí..."** (*Create a GPO in this domain, and Link it here...*)
3. Introducir el nombre de la GPO
4. La GPO se crea y vincula automáticamente a esa ubicación

<figure markdown="span" align="center">
    ![](./imgs/directivas/crear_directiva_desde_OU.png){ width="70%" }
    <figcaption>Nueva directiva de grupo en Unidad Organizativa y vincularla.</figcaption>
</figure>


!!! warning "Diferencia importante"
    Con el primer método, la GPO se crea pero **no se vincula** automáticamente. Con el segundo método, se crea **y vincula** al mismo tiempo.


## Vinculación de GPO

Una vez creada una GPO, debe **vincularse** a un contenedor (sitio, dominio u OU) para que tenga efecto. Una misma GPO puede estar vinculada a múltiples ubicaciones.

### Vincular una GPO existente

**Pasos:**

1. En GPMC, navegar hasta la **ubicación** deseada (dominio o OU)
2. Hacer clic derecho sobre ella
3. Seleccionar **"Vincular un GPO existente..."** (*Link an Existing GPO...*)
4. Elegir la GPO de la lista
5. Hacer clic en **"Aceptar"**

<figure markdown="span" align="center">
    ![](./imgs/directivas/vincular_directiva.png){ width="70%" }
    <figcaption>Vincular directiva existente a UO.</figcaption>
</figure>

### Desvincular una GPO

Para eliminar el vínculo sin borrar la GPO:

1. Navegar hasta la ubicación vinculada
2. Hacer clic derecho sobre el **vínculo de la GPO**
3. Seleccionar **"Eliminar"** y confirmar que se elimina **el vínculo**

!!! danger "Atención: Eliminar vs Desvincular"
    * **Eliminar un vínculo** (clic derecho sobre el vínculo, debajo del dominio u OU): solo elimina el vínculo, la GPO sigue existiendo en "Objetos de directiva de grupo".
    * **Eliminar la GPO** (clic derecho sobre la GPO dentro de "Objetos de directiva de grupo"): elimina la GPO **y todos sus vínculos** de Active Directory.


### Habilitar y deshabilitar vínculos de GPO

Los vínculos de GPO pueden habilitarse o deshabilitarse temporalmente sin eliminarlos:

**Deshabilitar un vínculo:**

1. Navegar hasta la ubicación donde está vinculada la GPO
2. Hacer clic derecho sobre el **vínculo**
3. Desmarcar **"Vínculo habilitado"** (*Link Enabled*)

El vínculo aparecerá en **gris** indicando que está deshabilitado.

!!! tip "Uso práctico"
    Esto es útil para probar el impacto de una GPO o deshabilitarla temporalmente sin perder la configuración.


<figure markdown="span" align="center">
    ![](./imgs/directivas/gpo_vinculo_habilitado.png){ width="80%" }
    <figcaption>Vinculo Habilitado o Deshabilitado.</figcaption>
</figure>


## Editar y configurar una GPO

Una vez creada la GPO, es necesario **editarla** para añadir las configuraciones deseadas.

Las directivas de grupo son, en esencia, **un conjunto de opciones y características del sistema operativo** que se pueden activar, desactivar o configurar de forma centralizada. Cada directiva representa una configuración específica (como "longitud mínima de contraseña", "ocultar panel de control" o "instalar software automáticamente") que normalmente se configuraría manualmente en cada equipo. Mediante GPO, el administrador simplemente **habilita, deshabilita o ajusta** estos parámetros en el servidor, y se aplican automáticamente a todos los equipos y usuarios del dominio según corresponda.

El trabajo del administrador consiste en **navegar por el árbol de directivas disponibles**, localizar las configuraciones relevantes para su organización, y establecer su estado y valores. Windows proporciona **miles de directivas predefinidas** organizadas en categorías lógicas, listas para ser configuradas según las necesidades de seguridad, productividad y estandarización del entorno.

### Acceder al Editor de directivas

1. En GPMC, hacer clic derecho sobre la GPO en **"Objetos de directiva de grupo"**
2. Seleccionar **"Editar"**
3. Se abre el **Editor de administración de directivas de grupo**

<figure markdown="span" align="center">
    ![](./imgs/directivas/detalles_confiuracion_directiva.png){ width="80%" }
    <figcaption>Menú contextual de una GPO mostrando las opciones, con "Editar" resaltada.</figcaption>
</figure>

### Configurar una directiva

**Ejemplo: Bloquear la barra de tareas**

1. Navegar por el árbol hasta la directiva deseada:
    ```
    Configuración de usuario
    └── Directivas
       └── Plantillas administrativas
           └── Menú Inicio y barra de tareas
    ```

2. En el panel derecho aparecen las posibles opciones que podemos modificar sobre estos elementos y debemos hacer **doble clic** sobre la configuración que deseemos habilitar (o deshabilitar en caso de tenerla previamente habilitada)
   
    <figure markdown="span" align="center">
        ![](./imgs/directivas/directiva_seleccion_configuracion.png){ width="70%" }
        <figcaption>Ventana de propiedades de una directiva.</figcaption>
    </figure>

3. Seleccionar el estado deseado:
    * **No configurada**: La GPO no modifica esta configuración (por defecto)
    * **Habilitada**: Activa la directiva
    * **Deshabilitada**: Desactiva explícitamente la directiva
   
    <figure markdown="span" align="center">
        ![](./imgs/directivas/directiva_habiliada_deshabilitada.png){ width="70%" }
        <figcaption>Ventana de propiedades de una directiva.</figcaption>
    </figure>

4. (Opcional) Configurar opciones adicionales si las hay

5. (Opcional) Añadir un **comentario** para documentar el propósito

6. Hacer clic en **"Aceptar"**


!!! info "Estados de una directiva"
    * **No configurada**: La GPO no toca esa configuración
    * **Habilitada**: Activa la función o restricción
    * **Deshabilitada**: Desactiva explícitamente (diferente a "no configurada")

### Ver la configuración de una GPO

Para consultar qué configuraciones tiene una GPO sin editarla:

1. En GPMC, seleccionar la GPO (un solo clic)
2. En el panel derecho, ir a la pestaña **"Configuración"**
3. Se muestra un informe jerárquico de todas las configuraciones aplicadas

**Qué muestra:**

* Lista de directivas **habilitadas** y **deshabilitadas**
* Valores configurados
* Organización por categorías (Seguridad, Software, Plantillas administrativas, etc.)

**Navegación:**

* **"Mostrar todo"**: Expande todas las secciones
* **"Ocultar todo"**: Contrae todas las secciones
* Solo aparecen directivas que están **configuradas** (no las que están en "No configurada")

<figure markdown="span" align="center">
    ![](./imgs/directivas/detalles_confiuracion_directiva.png){ width="80%" }
    <figcaption>Ventana de propiedades de una directiva.</figcaption>
</figure>


## Ámbito de aplicación

El ámbito de una GPO determina **a quién afecta** y puede configurarse mediante varios mecanismos:

### Ubicación del vínculo

La ubicación donde se vincula la GPO determina el ámbito básico:

| Ubicación | Afecta a |
|-----------|----------|
| **Sitio** | Todos los usuarios y equipos del sitio AD |
| **Dominio** | Todos los usuarios y equipos del dominio |
| **OU** | Solo usuarios y equipos de esa OU (y sub-OU si hereda) |

<figure markdown="span" align="center">
    ![](./imgs/directivas/ambito_directiva.png){ width="80%" }
    <figcaption>Ámbito de aplicación de una directiva.</figcaption>
</figure>

### Filtrado de seguridad (Security Filtering)

Permite **restringir** la aplicación de la GPO a usuarios, grupos o equipos específicos dentro del ámbito de vinculación.

**Configurar filtrado de seguridad:**

1. Seleccionar la GPO en GPMC
2. En el panel derecho, ir a la pestaña **"Ámbito"** (*Scope*)
3. En la sección **"Filtrado de seguridad"** (*Security Filtering*):
    * Añadir entidades: clic en **"Agregar..."**
    * Eliminar entidades: seleccionar y clic en **"Quitar"**

!!! info "Permisos necesarios"
    Para que una GPO se aplique, la entidad debe tener los permisos:
    
    * **Lectura** (Read)
    * **Aplicar directiva de grupo** (Apply Group Policy)

!!!example "**Ejemplo práctico:**"

    Crear una GPO vinculada al dominio pero que solo afecte a los usuarios del grupo `gComercial` (departamento de ventas):

    1. Crear la GPO `Config Ventas`
    2. Vincularla al dominio
    3. En **Filtrado de seguridad**, **quitar** "Usuarios autentificados" (*Authenticated Users*)
    4. **Agregar** el grupo `gComercial`
    5. **Paso obligatorio**: en la pestaña **"Delegación"**, **Agregar...** → `Equipos del dominio` (*Domain Computers*) con permiso **Lectura** (sin "Aplicar directiva de grupo")

    <figure markdown="span" align="center">
        ![](./imgs/directivas/gpto_ventas.png){ width="80%" }
        <figcaption>Filtrado de seguridad.</figcaption>
    </figure>

!!! danger "No olvides el paso 5 (MS16-072)"
    Desde la actualización de seguridad **MS16-072** (2016), el equipo cliente lee las GPO de usuario **con su propia cuenta de equipo**. Si quitas "Usuarios autentificados" y el equipo no tiene permiso de **Lectura** sobre la GPO, la directiva **no se aplica** a nadie y `gpresult` la muestra como **denegada / inaccesible**. GPMC muestra un aviso al quitar "Usuarios autentificados": no lo ignores.

!!!note "Filtrado vs ubicación"

    Es siempre aconsejable ubicar correctamente las directivas en las **Unidades Organizativas** adecuadas que ubicarlas en el dominio directamente y filtrar por **grupos**. Para las GPO de **usuario** es mejor dejar en este filtrado "**Usuarios autentificados**" (que incluye también a las cuentas de equipo) y usar el filtrado por grupos solo cuando la estructura de OU no permita resolverlo. Para las GPO de **equipo**, ver el siguiente cuadro.

!!! tip "Buena práctica: cada GPO es de equipo o de usuario"
    Para saber siempre a quién va dirigida una GPO, conviene que cada una configure **solo** la parte de **equipo** o **solo** la de **usuario**, no las dos. En una GPO de **equipo**:

    1. Los equipos deben estar en la **OU** donde está vinculada. Recuerda que *Computers* es un contenedor, no una OU, y no admite vínculos de GPO.
    2. En **Filtrado de seguridad**, quitar "Usuarios autentificados" y **agregar** `Equipos del dominio` (*Domain Computers*). Así queda explícito que la GPO se aplica a equipos. Este grupo no incluye a los controladores de dominio.
    3. En **Estado de GPO**, marcar **Configuración de usuario deshabilitada** (ver [Deshabilitar secciones de una GPO](#deshabilitar-secciones-de-una-gpo)).

    En una GPO de **usuario** el cambio **no es simétrico**: si se sustituye "Usuarios autentificados" por un grupo de usuarios, hay que dar **Lectura** a los equipos en *Delegación* (paso 5 del ejemplo anterior, MS16-072). Si no, la GPO no se aplica.

### Filtros WMI (Windows Management Instrumentation)

Los **filtros WMI** permiten aplicar GPO basándose en características del sistema, como:

* Versión del sistema operativo
* Espacio libre en disco
* Tipo de hardware
* Configuración de red

**Crear un filtro WMI:**

1. En GPMC, expandir el dominio
2. Hacer clic derecho en **"Filtros WMI"** (*WMI Filters*)
3. Seleccionar **"Nuevo"**
4. Introducir nombre y descripción
5. Añadir **consultas WMI**
6. Guardar el filtro

**Aplicar filtro WMI a una GPO:**

1. Seleccionar la GPO en GPMC
2. En la pestaña **"Ámbito"**, sección **"Filtrado WMI"** (*WMI Filtering*)
3. Seleccionar el filtro del desplegable

**Ejemplo de consulta WMI:**

```sql
-- Aplicar solo a equipos cliente (Windows 10/11), no a servidores
-- ProductType: 1 = estación de trabajo, 2 = controlador de dominio, 3 = servidor miembro
SELECT * FROM Win32_OperatingSystem WHERE Version LIKE "10.%" AND ProductType = "1"

-- Aplicar solo a Windows 11 (las compilaciones de Windows 11 empiezan en 22000)
SELECT * FROM Win32_OperatingSystem WHERE BuildNumber >= 22000 AND ProductType = "1"

-- Aplicar solo a equipos con más de 100GB libres
SELECT * FROM Win32_LogicalDisk WHERE FreeSpace > 107374182400 AND DriveType = 3
```

!!! warning "Windows 10, 11 y Server comparten versión 10.0"
    Windows 10, Windows 11 y Windows Server 2016 a 2025 devuelven todos `Version = 10.0.xxxxx`. Un filtro solo con `Version LIKE "10.%"` se aplicaría también a los servidores; por eso se añade `ProductType` y, si hace falta distinguir Windows 11, `BuildNumber`.

<figure markdown="span" align="center">
    ![](./imgs/directivas/filtrosWMI.png){ width="80%" }
    <figcaption>Creación de filtros WMI.</figcaption>
</figure>

!!! warning "Rendimiento"
    Los filtros WMI requieren procesamiento adicional y pueden ralentizar la aplicación de GPO. Úsalos solo cuando el filtrado de seguridad no sea suficiente.

## Deshabilitar secciones de una GPO

Si una GPO solo necesita configurar equipos o usuarios (no ambos), se puede **deshabilitar la sección no utilizada** para mejorar el rendimiento:

1. Hacer clic derecho sobre la GPO
2. Seleccionar **"Estado de GPO"** (*GPO Status*)
3. Elegir una opción:
    * **Configuración de usuario deshabilitada**: solo se aplica la configuración de equipo
    * **Configuración del equipo deshabilitada**: solo se aplica la configuración de usuario
    * **Todas las opciones de configuración deshabilitadas**: la GPO no se aplica (aunque siga vinculada)

<figure markdown="span" align="center">
    ![](./imgs/directivas/estado_directiva.png){ width="80%" }
    <figcaption>Opciones de estado de una directiva.</figcaption>
</figure>

## Copiar y guardar copias de seguridad de GPO

### Realizar copia de seguridad

Es fundamental realizar copias de seguridad de las GPO antes de modificaciones importantes:

1. Hacer clic derecho sobre la GPO en GPMC
2. Seleccionar **"Copia de seguridad..."** (*Back Up...*)
3. Elegir ubicación de destino
4. Introducir descripción (opcional)
5. Hacer clic en **"Copia de seguridad"**

#### Restaurar desde copia de seguridad

1. Hacer clic derecho sobre la GPO
2. Seleccionar **"Restaurar desde copia de seguridad..."** (*Restore from Backup...*)
3. Elegir la ubicación de las copias
4. Seleccionar la copia a restaurar
5. Confirmar la restauración

<figure markdown="span" align="center">
    ![](./imgs/directivas/guardarGPO.png){ width="80%" }
    <figcaption>Menú guardar copia de seguridad de GPO y restaurar.</figcaption>
</figure>

#### Copiar una GPO

Para duplicar una GPO existente:

1. Hacer clic derecho sobre la GPO de origen
2. Seleccionar **"Copiar"**
3. Hacer clic derecho sobre **"Objetos de directiva de grupo"**
4. Seleccionar **"Pegar"**
5. Elegir los permisos de la nueva GPO:
    * **Usar los permisos predeterminados para los nuevos GPO**
    * **Conservar los permisos existentes** (copia los permisos de la GPO original)

La copia se crea **sin vínculos**: hay que vincularla después donde corresponda.

!!! tip "Uso de copias"
    Las copias son útiles para crear variantes de GPO similares o para probar cambios sin afectar la GPO original.

!!! info "Desde PowerShell"
    El módulo `GroupPolicy` (incluido con GPMC/RSAT) permite automatizar estas tareas:

    ```powershell
    New-GPO -Name "CONFIG-Ventas" | New-GPLink -Target "OU=Ventas,DC=empresa,DC=local"
    Backup-GPO -Name "CONFIG-Ventas" -Path "C:\BackupsGPO"
    Copy-GPO -SourceName "CONFIG-Ventas" -TargetName "CONFIG-Ventas-Pruebas"
    ```



## Delegación de permisos en GPO

La **delegación** es el proceso de otorgar permisos específicos a usuarios o grupos para que puedan realizar tareas administrativas sobre las GPO sin necesidad de ser administradores del dominio.

Siguiendo el **principio de mínimo privilegio**, la delegación permite:

* **Reducir riesgos de seguridad**: Menos cuentas con privilegios totales
* **Distribuir responsabilidades**: Cada departamento gestiona sus propias directivas
* **Mejorar eficiencia**: No todo depende del equipo de IT central

!!! example "Ejemplo práctico"
    El responsable IT del departamento de Marketing puede editar la GPO "CONFIG-Marketing" y vincularla a su OU, pero **no puede** modificar GPO de otros departamentos ni configuraciones críticas del dominio.

### Tipos de permisos en GPO

Los permisos más comunes que se pueden delegar son:

| Permiso | Qué permite hacer |
|---------|-------------------|
| **Lectura** | Ver la configuración de la GPO y generar informes |
| **Editar configuración** | Modificar los parámetros de la GPO |
| **Editar configuración, eliminar, modificar seguridad** | Control total: editar, eliminar y cambiar permisos |
| **Vincular GPO** | Vincular/desvincular GPO a una OU específica |
| **Crear objetos GPO** | Crear nuevas GPO en el dominio |

!!! info "Permisos para aplicación de GPO"
    Para que una GPO se aplique a un usuario/equipo, debe tener:
    
    * ✅ Lectura (Read)
    * ✅ Aplicar directiva de grupo (Apply Group Policy)

### Ver permisos actuales de una GPO

1. En GPMC, seleccionar la GPO en "Objetos de directiva de grupo"
2. En el panel derecho, ir a la pestaña **"Delegación"**
3. Ver la lista de usuarios/grupos con permisos

**Permisos por defecto al crear una GPO:**

* Administradores del dominio: Control total
* Administradores de organización: Control total
* SISTEMA y Usuarios autenticados: Lectura y aplicar

<figure markdown="span" align="center">
    ![](./imgs/directivas/delegacion_directivas.png){ width="80%" }
    <figcaption>Pestaña "Delegación" mostrando la tabla con nombres de usuarios/grupos y sus permisos.</figcaption>
</figure>

### Delegar permisos sobre una GPO

**Pasos:**

1. Seleccionar la GPO en "Objetos de directiva de grupo"
2. Ir a la pestaña **"Delegación"**
3. Hacer clic en **"Agregar..."**
4. Escribir el nombre del usuario o grupo → **"Comprobar nombres"** → **"Aceptar"**
5. Seleccionar el nivel de permiso:
    * Lectura
    * Editar configuración
    * Editar configuración, eliminar, modificar seguridad
6. Hacer clic en **"Aceptar"**

**Para permisos más específicos:**

1. Hacer clic derecho sobre la GPO → **"Propiedades"**
2. Pestaña **"Seguridad"**
3. Agregar usuarios/grupos y configurar permisos detallados
4. Aplicar cambios

### Delegar la creación de GPO

Para permitir que un usuario pueda crear nuevas GPO:

1. En GPMC, seleccionar el contenedor **"Objetos de directiva de grupo"**
2. En el panel derecho, pestaña **"Delegación"**
3. **"Agregar..."** → seleccionar el usuario/grupo → **"Aceptar"**

También se puede añadir al usuario al grupo integrado **"Propietarios del creador de directivas de grupo"** (*Group Policy Creator Owners*). En ambos casos el usuario podrá **editar las GPO que él cree**, pero no vincularlas (eso es otro permiso, ver siguiente apartado).

### Delegar la vinculación de GPO a una OU

Para permitir vincular GPO a una OU específica:

**Opción A, desde GPMC:**

1. Seleccionar la **OU** en GPMC
2. En el panel derecho, pestaña **"Delegación"**
3. En "Permiso", elegir **"Vincular GPO"** → **"Agregar..."** → seleccionar usuario/grupo → **"Aceptar"**

**Opción B, desde Usuarios y equipos de Active Directory:**

1. Clic derecho sobre la **OU** → **"Delegar control..."**
2. **"Agregar..."** → seleccionar usuario/grupo → **"Siguiente"**
3. Marcar la tarea **"Administrar vínculos de directiva de grupo"**
4. **"Siguiente"** → **"Finalizar"**

**Qué puede hacer el usuario:**

* ✅ Vincular/desvincular GPO de esa OU
* ✅ Cambiar orden de vínculos y marcar como Forzado
* ❌ NO puede editar el contenido de las GPO

### Quitar permisos delegados

1. Seleccionar la GPO → Pestaña **"Delegación"**
2. Seleccionar el usuario/grupo
3. Hacer clic en **"Quitar"**
4. Confirmar

!!!tip "Buenas prácticas"

    * **Delega a grupos, no a usuarios individuales**: Más fácil de gestionar
    * **Mínimo privilegio**: Solo los permisos necesarios para la tarea
    * **Documenta**: Registra quién tiene permisos y por qué
    * **Revisa periódicamente**: Audita y revoca permisos innecesarios
    * **Separa responsabilidades**: Quien crea ≠ quien vincula ≠ quien aprueba

!!! warning "Seguridad"
    Ten especial cuidado al delegar permisos sobre GPO de seguridad críticas. Una mala configuración puede comprometer todo el dominio.

