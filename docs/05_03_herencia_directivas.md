---
title: Herencia de directivas
description:  Gestión del dominio en Windows Server. Herencia de directivas
---

Las directivas de grupo siguen un modelo de **herencia jerárquica**, donde las configuraciones se propagan desde los niveles superiores hacia los inferiores.

### Funcionamiento de la herencia

* Las **OU hijas** heredan las GPO de las **OU padres**
* Un usuario u ordenador puede recibir configuraciones de **múltiples GPO**
* Las configuraciones **no conflictivas** se acumulan
* Las configuraciones **conflictivas** se resuelven según la prioridad

<figure markdown="span" align="center">
  ![](./imgs/directivas/gpo-plan-inheritance.gif){ width="80%" }
  <figcaption>Herencia de directivas. Ejemplo.</figcaption>
</figure>


## Modificadores de herencia

Existen mecanismos para alterar el comportamiento por defecto:

### 1. Exigido (Enforced) - "Esta GPO no se puede sobrescribir"

Cuando se marca una GPO como **"Exigido"**, sus configuraciones **no pueden ser sobrescritas** por GPO de niveles inferiores, independientemente de la jerarquía.

**Uso de Exigido**

* La GPO marcada como `Exigido` gana a cualquier GPO no exigida de los niveles inferiores
* Las GPO exigidas se procesan **al final**, por lo que sobrescriben cualquier configuración conflictiva
* **Ignora** el Bloquear Herencia de OUs inferiores
* Si hay **varias GPO exigidas** en conflicto, **gana la del nivel superior** (una exigida en el dominio gana a una exigida en una OU). Es al revés que en la herencia normal: así el nivel superior siempre tiene la última palabra.

!!!example "**Ejemplo práctico:**"

    ```
    Dominio: empresa.local
    ├── GPO-Dominio: "Fondo corporativo azul" ⚠️ EXIGIDO
    │
    └── OU: Marketing
        └── GPO-Marketing: "Fondo corporativo rojo"
    ```

    **Resultado para usuarios en OU Marketing:**

    - Aunque GPO-Marketing está más abajo en la jerarquía, el fondo será **AZUL** porque GPO-Dominio tiene Exigido
    - Las configuraciones de GPO-Dominio con Exigido siempre prevalecen

**¿Cuándo usar Enforced/Exigido?**

* **Políticas de seguridad corporativas** obligatorias para toda la organización
* **Requisitos legales o normativos** que no pueden ser modificados
* **Configuraciones críticas** que deben aplicarse sin excepciones

!!! example "Casos de uso reales"
    * Política de contraseñas mínima de 12 caracteres
    * Instalación obligatoria de software antivirus
    * Restricciones de instalación de software no autorizado
    * Configuraciones de auditoría de seguridad

**Cómo activar `Exigido`:**

1. En GPMC, navegar hasta la **ubicación donde está vinculada la GPO**
2. Hacer clic derecho sobre el **vínculo de la GPO** (no sobre la GPO en "Objetos de directiva de grupo")
3. Seleccionar **"Exigido"** (aparecerá una marca ✓)
4. El vínculo mostrará un **icono de candado** 🔒


<figure markdown="span" align="center">
  ![](./imgs/directivas/directiva_exigido.png){ width="70%" }
  <figcaption>Menú contextual de un vínculo de GPO mostrando la opción "Exigido" marcada, y el árbol de GPMC con el icono de candado junto al nombre de la GPO vinculada.</figcaption>
</figure>


### 2. Bloqueo de herencia (Block Inheritance) 

Se puede aplicar **Bloquear Herencia** a una OU para **impedir** que reciba GPO vinculadas a niveles superiores (dominio, sitio, OUs padres), es como decir **"No quiero heredar GPO superiores"**. Sin embargo, las GPO marcadas como "Exigido" **ignoran** este bloqueo.

**¿Qué hace Bloquear Herencia?**

* Bloquea **todas** las GPO vinculadas a niveles superiores (sitio, dominio y OU padres)
* **No** bloquea las GPO vinculadas a la propia OU ni a sus sub-OU
* **No** bloquea la directiva **local** del equipo
* Las GPO con **Exigido** ignoran este bloqueo y se aplican igualmente

!!! example "**Ejemplo práctico:**"

    ```
    Dominio: empresa.local
    ├── GPO-Dominio-A: "Configuración general"
    ├── GPO-Dominio-B: "Restricciones básicas"
    │
    └── OU: Desarrollo 🛡️ BLOCK INHERITANCE
        └── GPO-Dev: "Herramientas desarrollo"
    ```

    **Resultado para usuarios en OU Desarrollo:**

    - GPO-Dominio-A: ❌ **Bloqueada**
    - GPO-Dominio-B: ❌ **Bloqueada**
    - GPO-Dev: ✅ **Se aplica** (está vinculada directamente a la OU)

**¿Cuándo usar Bloquear Herencia?**

* **Departamentos con total autonomía** administrativa
* **Entornos de desarrollo o pruebas** que requieren configuraciones específicas
* **OUs con requisitos completamente diferentes** al resto de la organización

!!! warning "Usar con precaución"
    Bloquear Herencia puede provocar que políticas de seguridad importantes no se apliquen. Solo debe usarse cuando sea estrictamente necesario y con plena comprensión de las consecuencias. **Documenta siempre** por qué se activó el bloqueo.

**Cómo activar Bloquear Herencia:**

1. En GPMC, hacer clic derecho sobre la **OU**
2. Seleccionar **"Bloquear Herencia"** (aparecerá una marca ✓)
3. La OU mostrará un **icono de escudo azul** 🛡️

<figure markdown="span" align="center">
  ![](./imgs/directivas/directiva_bloquear_herencia.png){ width="70%" }
  <figcaption>Menú contextual de una OU mostrando la opción "Bloquear Herencia" y el árbol de GPMC con el icono de escudo azul junto al nombre de la OU.</figcaption>
</figure>


## `Exigido` vs `Bloquear Herencia`

Debemos tener claro qué es lo que pasa cuando existe conflicto entre estas dos opciones y saber cual de las dos tiene más prioridad a la hora de aplicarse. 

La solución es sencilla: **`EXIGIDO` SIEMPRE GANA**. Una GPO con `Exigido` se aplica **incluso si hay `Bloquear Herencia`** en el camino.

!!!example "**Ejemplo del conflicto:**"

    ```
    Dominio: empresa.local
    ├── GPO-Seguridad: "Antivirus corporativo" ⚠️ EXIGIDO
    │
    └── OU: Laboratorio 🛡️ BLOCK INHERITANCE
        └── GPO-Lab: "Configuración laboratorio"
    ```

    **Resultado para usuarios en OU Laboratorio:**

    - GPO-Seguridad: ✅ **Se aplica** (Exigido ignora Bloquear Herencia)
    - GPO-Lab: ✅ **Se aplica**

**Regla de oro:**

```
EXIGIDO > Bloquear Herencia
```

!!! info "Jerarquía de prioridad completa"
    1. **GPO con Exigido** (máxima prioridad; entre varias exigidas, gana la de nivel superior)
    2. **GPO de OU más específica** (más cercana al objeto)
    3. **GPO de OU padre**
    4. **GPO de dominio**
    5. **GPO de sitio**
    6. **GPO local** (menor prioridad)
    
    Un **Bloquear Herencia** en una OU bloquea las GPO **heredadas** (puntos 3, 4 y 5, siempre que no estén exigidas). **No** bloquea las GPO vinculadas a esa misma OU (punto 2), ni las exigidas (punto 1), ni la directiva local (punto 6).


## Visualización de la herencia: pestaña "Herencia de directivas de grupo"

Para verificar exactamente qué GPO se aplican a una OU y en qué orden:

1. En GPMC, seleccionar la **OU** deseada
2. En el panel derecho, ir a la pestaña **"Herencia de directivas de grupo"** (*Group Policy Inheritance*)
3. Ver la lista ordenada que muestra:
    - **Prioridad** (*Precedence*): 1 = máxima prioridad
    - **GPO**: nombre de la directiva
    - **Ubicación** (*Location*): dónde está vinculada (dominio, OU padre, OU actual)
    - Si el vínculo es **Exigido**, si está **habilitado** y el estado de la GPO

**Interpretación:**

* **Prioridad 1** = se aplica la última y gana en caso de conflicto
* Las GPO **exigidas** aparecen siempre al principio de la lista
* Si la OU tiene Bloquear Herencia, solo aparecen las GPO vinculadas a la propia OU y las GPO exigidas de niveles superiores

!!! info "Desde PowerShell"
    ```powershell
    Get-GPInheritance -Target "OU=Ventas,DC=empresa,DC=local"
    Set-GPInheritance -Target "OU=Desarrollo,DC=empresa,DC=local" -IsBlocked Yes
    Set-GPLink -Name "SEC-Antivirus" -Target "DC=empresa,DC=local" -Enforced Yes
    ```

<figure markdown="span" align="center">
  ![](./imgs/directivas/gpo_herencia_demo.png){ width="80%" }
  <figcaption>Pestaña "Group Policy Inheritance" completa mostrando una tabla con varias GPO, sus números de precedencia (1, 2, 3...), ubicaciones, y columnas indicando Exigido y Link Enabled.</figcaption>
</figure>


## Ejemplos completos de herencia

A continuación tenemos dos ejemplos de aplicación de directivas con herencias:

!!!example "**Escenario 1 de ejemplo:**"

    ```
    Dominio: empresa.local
    │
    ├── GPO-A: "Política antivirus" ⚠️ EXIGIDO
    ├── GPO-B: "Configuración escritorio corporativo"
    │
    ├── OU: Ventas
    │   ├── GPO-C: "Aplicaciones ventas"
    │   │
    │   └── OU: Ventas-Internacional 🛡️ BLOCK INHERITANCE
    │       └── GPO-D: "Config internacional" ⚠️ EXIGIDO en este nivel
    │
    └── OU: IT
        └── GPO-E: "Herramientas IT"
    ```

    **Usuario en "Ventas-Internacional" recibe:**

    1. ✅ **GPO-A** (Exigido desde dominio) → Ignora Bloquear Herencia
    2. ❌ **GPO-B** → Bloqueada por Bloquear Herencia
    3. ❌ **GPO-C** (de OU padre "Ventas") → Bloqueada por Bloquear Herencia
    4. ✅ **GPO-D** (de su propia OU)

    **Orden de aplicación (prioridad):**

    | Precedence | GPO | Motivo |
    |------------|-----|--------|
    | 1 | GPO-A | EXIGIDO desde dominio (máxima prioridad) |
    | 2 | GPO-D | Vinculada a su OU (siguiente prioridad) |


    <figure markdown="span" align="center">
        ![](./imgs/directivas/directiva_bloquear_herencia.png){ width="70%" }
        <figcaption>Ventana de GPMC mostrando el resultado de "Group Policy Inheritance" para esta OU específica, con las dos GPO listadas y sus respectivas precedencias.</figcaption>
    </figure>



!!!example "Escenario 2 de ejemplo"

    ```
    Dominio: empresa.local
    │
    ├── GPO-A: "Política antivirus" ⚠️ EXIGIDO
    ├── GPO-B: "Fondo corporativo"
    │
    ├── OU: Administración
    │   └── GPO-C: "Restricciones admin"
    │
    └── OU: Desarrollo 🛡️ BLOCK INHERITANCE
        ├── GPO-D: "Herramientas dev"
        │
        └── OU: Desarrollo-Junior ⚠️ GPO-E vinculada con EXIGIDO
            └── GPO-F: "Restricciones junior"
    ```

    **Usuario en OU "Desarrollo-Junior" recibe:**

    1. ✅ **GPO-A** (Exigido desde dominio) - Pasa el Bloquear Herencia
    2. ❌ **GPO-B** - Bloqueada por Bloquear Herencia de "Desarrollo"
    3. ❌ **GPO-C** - No le afecta (está en otra rama)
    4. ✅ **GPO-D** (OU padre "Desarrollo")
    5. ✅ **GPO-E** (Exigido en su OU)
    6. ✅ **GPO-F** (Su propia OU)

    **Orden de prioridad final:**

    ```
    GPO-A (Exigido dominio)  ← Máxima prioridad
    GPO-E (Exigido en OU)    ← Alta prioridad
    GPO-F                     ← Prioridad media
    GPO-D                     ← Menor prioridad
    ```


## Directivas en conflicto

Cuando dos o más directivas configuran el mismo parámetro con valores diferentes:

| Situación | Resultado |
|-----------|-----------|
| GPO de dominio vs GPO de OU | **OU prevalece** |
| GPO con Exigido vs GPO normal | **Exigido prevalece** |
| Varias GPO en misma OU | **Orden de vínculo** (*Link Order*) **menor prevalece** (1 gana) |

!!! note "¿Y si chocan configuración de equipo y de usuario?"
    En general no pueden chocar, porque configuran cosas distintas. Solo unas pocas directivas existen en ambas ramas (*Configuración del equipo* y *Configuración de usuario*); en ese caso la ayuda de la propia directiva indica cuál prevalece, que suele ser la de equipo. Si necesitas que la configuración de usuario dependa **del equipo** en el que se inicia sesión (aulas, salas de reuniones...), usa el **procesamiento de bucle invertido** (ver más abajo).

!!! tip "Buena práctica"
    Documenta siempre las directivas aplicadas y su propósito. Utiliza nombres descriptivos para las GPO que indiquen claramente su función.


## Procesamiento de bucle invertido (*loopback*)

Normalmente, la **configuración de usuario** que recibe una persona depende de **la OU donde está su cuenta de usuario**, y la **configuración de equipo** depende de **la OU donde está el equipo**. Esto no sirve cuando queremos que el entorno de usuario dependa **del equipo** en el que se inicia sesión. Por ejemplo:

* Equipos de un **aula** o de una **biblioteca**: cualquier usuario que inicie sesión debe tener el escritorio bloqueado.
* **Servidores** o servidores de Escritorio remoto: los usuarios no deben recibir su configuración habitual.
* **Quioscos** o equipos de recepción.

El **procesamiento de bucle invertido** hace que el equipo aplique también la **configuración de usuario de las GPO vinculadas a la OU del equipo**.

<figure markdown="span" align="center">
  ![](./imgs/directivas/loopback.svg){ width="85%" }
  <figcaption>Procesamiento normal frente a bucle invertido en modo Combinar y Reemplazar.</figcaption>
</figure>

**Modos:**

| Modo | Configuración de usuario que se aplica |
|------|-----------------------------------------|
| **Combinar** (*Merge*) | Primero la de las GPO de la OU **del usuario** y después la de las GPO de la OU **del equipo**. En caso de conflicto **gana la del equipo**. |
| **Reemplazar** (*Replace*) | **Solo** la de las GPO de la OU **del equipo**. Se ignoran las GPO de usuario de la OU del usuario. |

**Cómo activarlo:**

1. Crear (o editar) una GPO **vinculada a la OU de los equipos** (por ejemplo, `OU=Aula1`)
2. Ir a:
    ```
    Configuración del equipo
    └── Directivas
        └── Plantillas administrativas
            └── Sistema
                └── Directiva de grupo
                    └── Configurar el modo de procesamiento de bucle invertido de la directiva de grupo de usuarios
    ```
3. **Habilitar** y elegir el modo **Combinar** o **Reemplazar**
4. En esa misma GPO (o en otra vinculada a la misma OU de equipos), configurar en **Configuración de usuario** lo que queramos aplicar a quien inicie sesión en esos equipos

!!! warning "Errores habituales con loopback"
    * La directiva de loopback es de **equipo**: debe aplicarse al **equipo** (GPO vinculada a la OU de equipos), no a la de usuarios.
    * Si se usa **filtrado de seguridad**, las GPO con configuración de usuario deben dar **Lectura** y **Aplicar directiva de grupo** a los **usuarios** que inician sesión (o dejar "Usuarios autentificados").
    * Con **Reemplazar**, el usuario pierde también sus GPO habituales (unidades de red, redirección...). Si las necesita, usa **Combinar**.
