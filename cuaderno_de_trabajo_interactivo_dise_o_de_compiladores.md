# Cuaderno de Trabajo Interactivo: Miniproyecto de Diseño de Compiladores

**Herramientas y arquitectura:** Flex $\rightarrow$ Bison $\rightarrow$ Código de Tres Direcciones (TAC) $\rightarrow$ Ensamblador Motorola 68HC11

---

## Datos del estudiante
* **Nombre completo:** ____________________________________________________

---

## Instrucciones de uso
Este cuaderno está diseñado para que construyas tu propio compilador paso a paso razonando el diseño antes de escribir una sola línea de código.

1. Completa cada tabla, pregunta guiada y ejercicio en los espacios designados (líneas o celdas en blanco).
2. En las secciones 4 (Análisis Semántico) y 5 (Código Intermedio) encontrarás explicaciones breves seguidas de ejercicios progresivos que parten de lenguajes conocidos antes de aterrizar en tu proyecto de 8 bits.
3. No consultes la **Sección 7 (Solucionario)** hasta haber intentado resolver los ejercicios por tu cuenta; úsala únicamente para validar tu razonamiento y corregir errores de concepto.

---

## Sección 1. Definición y diseño del lenguaje

Antes de construir el compilador, debes diseñar la especificación exacta de tu lenguaje fuente. Tu lenguaje se compilará finalmente hacia un microcontrolador **68HC11** (arquitectura de 8 bits), por lo que todas las decisiones de diseño deben respetar estrictamente los requisitos técnicos del proyecto.

### 1.1 Requisitos técnicos obligatorios
Tu lenguaje debe cumplir con las siguientes especificaciones:

1. **Tipos de datos y alcance:**
   * Solo existen declaraciones globales de variables de 8 bits con dos tipos posibles:
     * **Con signo (`signed`):** rango de $-128$ a $127$ (representación en complemento a dos).
     * **Sin signo (`unsigned`):** rango de $0$ a $255$.
2. **Identificadores:**
   * Alfanuméricos, iniciados obligatoriamente con una letra (`a-z`, `A-Z`) o un guion bajo (`_`).
3. **Literales numéricos:**
   * Decimales positivos y cero (ej. `0`, `42`, `255`).
   * Decimales negativos (ej. `-1`, `-128`).
   * Hexadecimales con prefijo obligatorio `0x` (ej. `0x0A`, `0xFF`). *Nota: la conversión final de estos literales a formato binario o hexadecimal de ensamblador la realizará el traductor al 68HC11.*
4. **Operaciones permitidas:**
   * Asignación.
   * Aritméticas: suma (`+`) y resta (`-`).
   * Lógicas bit a bit (*bitwise*): `AND`, `OR`, `XOR`.
   * *Restricción:* No se deben incluir operaciones de desplazamiento de bits (*bit shifts*).
5. **Control de flujo:**
   * Etiquetas de salto.
   * Sentencia `goto` directa (salto incondicional).
   * Sentencia `goto` condicional utilizando operadores relacionales (`==`, `!=`, `<`, `<=`, `>`, `>=`) o una expresión condicional compacta libre de ambigüedad.
6. **Reglas semánticas obligatorias:**
   * **Suma (`+`) y resta (`-`):** exigen que ambos operandos sean del mismo tipo; si difieren, producen un error semántico.
   * **Operaciones lógicas bit a bit (`AND`, `OR`, `XOR`):** permiten mezclar tipos. El resultado es `unsigned` si al menos uno de los operandos es `unsigned`, y es `signed` únicamente cuando ambos operandos son `signed`.
   * **Asignaciones:** se permite `unsigned <- unsigned`, `signed <- signed` y `signed <- unsigned` (conversión implícita permitida por la especificación del lenguaje; ten en cuenta que, al mantenerse el ancho fijo de 8 bits, los valores `unsigned` de 128 a 255 no se extienden a 16 bits, sino que se reinterpretan en complemento a dos). Se rechaza `unsigned <- signed` (error semántico).

### 1.2 Actividad: Diseña tu propia sintaxis
Define las decisiones libres de tu lenguaje completando la siguiente tabla. Asegúrate de que los símbolos elegidos no entren en conflicto entre sí.

| Elemento del lenguaje | Tu diseño / Símbolo elegido | Ejemplo válido en tu lenguaje |
| :--- | :--- | :--- |
| Palabra clave para entero `signed` de 8 bits | charged | charged x = -22; |
| Palabra clave para entero `unsigned` de 8 bits | neutron | neutron y = 4; |
| Operador de asignación | = | x = 22; |
| Operadores bit a bit (`AND`, `OR`, `XOR`) | AND, OR, XOR | x [AND, OR, XOR] y;|
| Delimitador de fin de sentencia | ; | charged x = 4; |
| Sintaxis de comentarios (línea y/o bloque) | * * | \*hola\* |
| Formato de definición de etiqueta | orbit | orbit CICLE: |
| Palabra clave y formato de `goto` directo | warp | warp CICLE; |
| Formato de `goto` condicional | if ([cond]) warp [label];| if (2 > 1) warp CICLE|
| Delimitadores de agrupación en expresiones | () | (x - (2 + 3))|

### 1.3 Actividad: Primer programa de prueba
Escribe un pequeño programa completo usando la sintaxis que acabas de definir. Debe incluir al menos: dos declaraciones globales (una `signed` y otra `unsigned`), un comentario, un literal hexadecimal `0x`, una operación aritmética, una operación lógica bit a bit, una etiqueta y un salto condicional.

```text
// Escribe tu programa de prueba aquí:
\* Este es el comienzo del  programa \*
charged x = -4;
neutron y = 1;

orbit L:
y = y OR 0xAB;
x = x + 1;
if (x <= 0) warp L;



```

---

## Sección 2. Análisis léxico (Flex)

El analizador léxico lee el código fuente carácter por carácter, descarta espacios en blanco y comentarios, y agrupa secuencias válidas de caracteres (lexemas) en unidades llamadas *tokens* que envía al analizador sintáctico.

> **Importante:** En esta sección no escribas código en C ni reglas en sintaxis de Flex. Concéntrate en el diseño lógico de los tokens, las expresiones regulares teóricas y el manejo de casos límite.

### 2.1 Inventario de tokens y expresiones regulares
Completa la tabla definiendo todos los tokens que necesitará tu lenguaje, la expresión regular que los reconoce y qué información adicional (atributo semántico) debe enviarse al *parser* junto con el token.

| Categoría léxica | Nombre sugerido del token | Expresión regular (notación estándar) | ¿Qué información semántica se envía al parser? (si aplica) |
| :--- | :--- | :--- | :--- |
| Tipo `signed` | `TOK_CHARGED` | `charged` | Ninguna (el tipo de token identifica que es `signed`). |
| Tipo `unsigned` | `TOK_NEUTRON` | `neutron` | Ninguna (el tipo de token identifica que es `unsigned`). |
| Identificadores | `TOK_ID` | `[a-zA-Z_][a-zA-Z0-9_]*` | La cadena de texto con el nombre del identificador (lexema). |
| Literal decimal (positivo o cero) | `TOK_DEC_POS` | `[0-9]+` | El valor numérico entero convertido. |
| Literal decimal negativo | `TOK_DEC_NEG` | `-[0-9]+` | El valor numérico entero con signo convertido. |
| Literal hexadecimal (`0x`) | `TOK_HEX` | `0[xX][0-9a-fA-F]+` | El valor numérico entero convertido desde base 16. |
| Operadores aritméticos (`+`, `-`) | `TOK_PLUS`, `TOK_MINUS` | `\+`, `-` | Ninguna. |
| Operadores bit a bit (`AND`, `OR`, `XOR`) | `TOK_AND`, `TOK_OR`, `TOK_XOR` | `AND`, `OR`, `XOR` | Ninguna. |
| Operadores relacionales | `TOK_EQ`, `TOK_NEQ`, `TOK_LT`, `TOK_GT`, `TOK_LE`, `TOK_GE` | `==`, `!=`, `<`, `>`, `<=`, `>=` | Ninguna. |
| Palabras clave de salto (`if`, `goto`, etc.) | `TOK_IF`, `TOK_ORBIT`, `TOK_WARP` | `if`, `orbit`, `warp` | Ninguna. |
| Delimitadores (fin de sentencia, `:`, `(`, `)`) | `TOK_SEMI`, `TOK_COLON`, `TOK_LPAREN`, `TOK_RPAREN`, `TOK_ASSIGN` | `;`, `:`, `\(`, `\)`, `=` | Ninguna. |

### 2.2 Preguntas guiadas sobre diseño y casos límite

1. **Conflicto entre palabras reservadas e identificadores:**  
   Si tus palabras reservadas (como el tipo `signed` o `goto`) también cumplen el patrón de un identificador, ¿cómo garantiza un analizador léxico como Flex que una palabra reservada no sea clasificada erróneamente como identificador?
   > *Respuesta:* Pidiendo que cuando se analice algún lexema, pase primero por analizar todos las palabras reservadas antes que los identificadores.

2. **La trampa del signo menos (`-`) en literales negativos vs. operador resta:**  
   Observa las dos expresiones siguientes: `a=-5;` y `a=b-5;` (sin espacios alrededor del guion). Si el analizador léxico tiene un patrón para números negativos como `-[0-9]+`, ¿qué problema ocurrirá al leer `b-5`? ¿Cómo decidirías resolver esta ambigüedad (en el léxico o delegando el signo unario al sintáctico)?
	   > *Respuesta:* El problema que podría ocurrir es que el parser reciba un token de id seguido de un token decimal negativo, caso para el cuál no existe algún caso en la gramática que lo acepte. Es mejor hacerlo con análisis sintáctico. Como flex carece de memoria, es mejor decidir reglas gramáticas en Bison que procesen los dos casos.

3. **Casos límite en literales hexadecimales (`0x`):**  
   ¿Qué debería ocurrir si el usuario escribe `0x`, `0x1G` o `0X1A`? Decide si aceptarás `0X` mayúscula, dígitos `a-f` minúsculas/mayúsculas, y explica cómo evitar que `0x1G` se parta silenciosamente en dos tokens válidos (`0x1` y `G`) o que `0x` se divida en el decimal `0` seguido del identificador `x`, cuidando el orden de las reglas en Flex.
   > *Respuesta:* No se aceptarán X mayúsculas para hexadecimales. Y en el caso de las letras que representan números, estas deberán ser mayúsculas. Este caso será cubierto por una regex cuyo lenguaje sean cadenas con dichas similitudes a los números hexadecimales. Esta regex será 0\[xX\]\[0-9a-zA-Z\]* esta regla será puesta después de la que describe `TOK_HEX`.

4. **Validación de rango de 8 bits:**  
   Si un alumno escribe el literal `300` o `-200`, ¿el analizador léxico debe rechazarlo como error léxico, o debe aceptarlo como un token numérico válido y dejar que el analizador semántico reporte *"constante fuera de rango de 8 bits"*? Justifica tu decisión.
   > *Respuesta:* Este error debe ser delegado al analizador semántico para mantener la simpleza del lexer. Esta es una restricción que puede ser atrapado más fácilmente mediante comparaciones lógicas que mediante matchings de regex.

5. **Manejo de caracteres inválidos y recuperación de errores:**  
   Supón que el código fuente contiene caracteres no permitidos por tu lenguaje (por ejemplo, `@`, `$` o `?`) en las líneas 3 y 12. ¿Cómo debes diseñar el manejo de errores léxicos para que el compilador informe ambos errores (con su ubicación exacta) en lugar de detenerse en la línea 3? ¿Debe el analizador continuar generando código si encontró errores léxicos?
   > *Respuesta:* Estableciendo un token que matchee estos casos. Que siga analizando los siguientes lexemas. Al final de la ejecución del lexer, se manda el token de error junto con la línea en lo que detectó. Esto puede ser logrado mediante un contador por cada salto de línea encontrado al momento de analizar los lexemas. Y al crear el token de error se le asigna el valor de la variable de salto de línea en ese momento.

---

## Sección 3. Análisis sintáctico (Bison)

El analizador sintáctico (*parser*) recibe la secuencia de tokens generada por Flex y verifica que respeten la estructura gramatical del lenguaje (Gramática Libre de Contexto), construyendo implícita o explícitamente un árbol sintáctico que refleja la jerarquía de las instrucciones y expresiones.

> **Importante:** Al igual que en la sección anterior, no escribas código de Bison ni C. Responde de manera conceptual y estructural.

### 3.1 Estructura general de la gramática

1. **Organización de declaraciones y sentencias:**  
   Dado que todas las variables de tu lenguaje son globales, existen dos formas comunes de estructurar un programa:
   * **Opción A:** Un bloque obligatorio de declaraciones globales al inicio, seguido por el bloque de sentencias ejecutables.
   * **Opción B:** Permitir intercalar declaraciones y sentencias en cualquier orden.
   
   ¿Cuál opción eliges para tu gramática y cómo afecta esa decisión a la facilidad de verificación en la tabla de símbolos?
   > *Respuesta:* 

2. **Recursividad en listas (analizadores LR / LALR como Bison):**  
   Para definir una lista de sentencias (`lista_sentencias`), puedes usar recursividad izquierda (`lista -> lista sentencia`) o recursividad derecha (`lista -> sentencia lista`). ¿Cuál conviene usar en Bison y por qué (piensa en el uso de la pila del analizador)?
   > *Respuesta:* 

3. **Declaraciones con o sin inicialización:**  
   ¿Tu gramática permitirá inicializar variables en la misma declaración (ej. `u contador = 0;`) o solo declararlas y luego asignarlas? Explica qué producciones necesitarías para soportar tu decisión.
   > *Respuesta:* 

### 3.2 Precedencia y asociatividad de operadores
Para evitar conflictos de desplazamiento/reducción (*shift/reduce*) en expresiones como `a + b AND c - d`, es indispensable establecer una jerarquía estricta de precedencia y asociatividad.

Ordena los operadores de tu lenguaje del nivel de mayor prioridad (1) al de menor prioridad (8), indicando su asociatividad (*Izquierda*, *Derecha* o *No asociativo*). *Nota: si decides sacar los operadores relacionales o la asignación fuera de las expresiones generales mediante reglas gramaticales dedicadas, indícalo en las últimas filas.*

| Prioridad | Grupo de operadores | Asociatividad | Justificación breve |
| :---: | :--- | :--- | :--- |
| **1 (Mayor)** | | | |
| **2** | | | |
| **3** | | | |
| **4** | | | |
| **5** | | | |
| **6** | | | |
| **7** | | | |
| **8 (Menor)** | | | |

**Pregunta de verificación:**  
En la expresión `x = a - b - c`, ¿por qué es crítico que la resta (`-`) sea asociativa por la izquierda y no por la derecha? Da un ejemplo numérico que demuestre la diferencia.
> *Respuesta:* 

### 3.3 Prevención de ambigüedades en etiquetas y saltos condicionales

1. **Condiciones sin ambigüedad:**  
   Si permitieras que los operadores relacionales (`<`, `==`, etc.) formaran parte de cualquier expresión aritmética general, alguien podría escribir `a = (b < c) + 1` o `if a < b < c goto L1`. ¿Cómo debes estructurar la regla gramatical de tu salto condicional para que solo acepte comparaciones claras y no ambiguas?
   > *Respuesta:* 

2. **Distinción entre etiqueta e inicio de asignación:**  
   Observa que tanto una asignación (`inicio = 5;`) como una etiqueta (`inicio:`) comienzan con un identificador (`ID`). ¿Por qué un analizador LALR(1) (con un token de anticipación o *lookahead*) puede distinguirlas sin ambigüedad? ¿Qué ocurriría si una etiqueta no tuviera un símbolo separador como `:`?
   > *Respuesta:* 

3. **Frontera entre sintaxis y semántica:**  
   Menciona tres errores que son sintácticamente válidos (Bison los aceptaría sin quejarse) pero que deben ser detectados en la siguiente fase (Análisis Semántico).
   1. 
   2. 
   3. 

---

## Sección 4. Análisis semántico

> **Nota pedagógica:** Esta es la fase donde tu compilador deja de revisar únicamente la "forma" del código y comienza a verificar su significado y coherencia lógica. Lee con calma la introducción y avanza paso a paso desde los ejemplos generales hasta las reglas específicas de tu lenguaje de 8 bits.

### 4.1 Introducción conceptual
Un programa puede estar perfectamente escrito a nivel léxico y sintáctico, pero carecer de sentido lógico. Por ejemplo, en español la oración *"El número siete comió una ecuación"* tiene sujeto, verbo y predicado correctos, pero es semánticamente inválida. En programación ocurre lo mismo al sumar tipos incompatibles o usar variables que nunca fueron declaradas.

El analizador semántico cumple tres grandes tareas:

1. **Gestión y validación de la Tabla de Símbolos (TS):** La tabla de símbolos es la estructura de datos central del compilador donde se registra cada identificador declarado (variables y etiquetas) junto con sus atributos (tipo, línea de declaración, etc.). Permite detectar:
   * **Redeclaraciones:** declarar dos veces la misma variable global (ej. declarar `x` como `signed` y más abajo volver a declarar `x`).
   * **Variables no declaradas:** intentar leer o asignar un valor a un identificador que no existe en la TS.
2. **Inferencia y comprobación de tipos en expresiones:** El compilador evalúa cada expresión de abajo hacia arriba (desde las variables y constantes hacia los operadores). Cada operador consulta los tipos de sus operandos, verifica si la combinación es válida y deduce el tipo resultante de la subexpresión para pasárselo al operador padre.
3. **Verificación de compatibilidad en asignaciones:** Cuando se evalúa `destino = expresion`, el compilador compara el tipo de `destino` (obtenido de la TS) con el tipo resultante de `expresion`. Dependiendo de las reglas del lenguaje, la asignación puede ser:
   * **Exacta:** mismo tipo en ambos lados.
   * **Conversión implícita permitida:** se acepta según las reglas de diseño del lenguaje (ya sea una promoción con ampliación de rango en lenguajes generales, o una reinterpretación de bits explícitamente autorizada en arquitecturas de ancho fijo).
   * **Incompatible (Error semántico):** viola las reglas de tipado del lenguaje y debe ser rechazada en compilación.

### 4.2 Ejercicios conceptuales generales (Analogía con `int`, `float`, `char`)
Antes de pasar al lenguaje de 8 bits, practica el razonamiento de inferencia de tipos usando un lenguaje modelo hipotético con tres tipos conocidos (`int`, `float`, `char`) regido por las siguientes reglas:

* **Regla A (Aritmética `+`, `-`, `*`):**
  * `int op int` $\rightarrow$ `int`
  * `float op float` $\rightarrow$ `float`
  * `int op float` o `float op int` $\rightarrow$ `float` (promoción automática de `int` a `float`)
  * Cualquier operación aritmética que involucre un `char` $\rightarrow$ **ERROR**
* **Regla B (Asignaciones):**
  * Se permite asignar un tipo a sí mismo (`int <- int`, `float <- float`, `char <- char`).
  * Se permite promoción `float <- int`.
  * Se prohíbe `int <- float` (pérdida de parte decimal) y cualquier asignación que mezcle `char` con `int` o `float` (**ERROR**).

Supón las siguientes declaraciones en la Tabla de Símbolos:
```c
int i, j;
float f, g;
char c;
```

Indica el tipo resultante (o `ERROR`) y justifica paso a paso tu respuesta en cada ejercicio:

* **Ejercicio 4.1:** `i + j`
  * **Resultado:** 
  * **Justificación:** 
* **Ejercicio 4.2:** `i + f`
  * **Resultado:** 
  * **Justificación:** 
* **Ejercicio 4.3:** `(i + j) * f`
  * **Tipo de `(i + j)`:** $\qquad\qquad$ $\rightarrow$ **Tipo final:** 
  * **Justificación:** 
* **Ejercicio 4.4:** `f = i + j`
  * **Tipo del lado derecho:** $\qquad\qquad$ $\rightarrow$ **Validez de la asignación (`OK` / `ERROR`):** 
  * **Justificación:** 
* **Ejercicio 4.5:** `i = f + 2` (donde `2` es `int`)
  * **Tipo del lado derecho:** $\qquad\qquad$ $\rightarrow$ **Validez de la asignación (`OK` / `ERROR`):** 
  * **Justificación:** 
* **Ejercicio 4.6:** `g = (c + i) * f`
  * **Validez (`OK` / `ERROR`):** 
  * **Justificación:** 
* **Ejercicio 4.7:** `i = k + 1`
  * **Validez (`OK` / `ERROR`):** 
  * **Justificación:** 

### 4.3 Aplicación al proyecto: Lenguaje de 8 bits (`signed` y `unsigned`)
Ahora trasladaremos exactamente este mismo mecanismo a las reglas obligatorias de tu proyecto, usando la abreviatura `s` para `signed` (8 bits, $-128$ a $127$) y `u` para `unsigned` (8 bits, $0$ a $255$).

#### Resumen formal de reglas semánticas del proyecto

| Categoría | Regla | Resultado / Validez |
| :--- | :--- | :--- |
| **Aritmética** (`+`, `-`) | `s op s` | `s` |
| | `u op u` | `u` |
| | `s op u` ó `u op s` | **ERROR** (exigen el mismo tipo) |
| **Lógica bit a bit** (`AND`, `OR`, `XOR`) | `s op s` | `s` |
| | `u op u`, `u op s`, `s op u` | `u` (es `u` si al menos un operando es `u`) |
| **Asignación** (`dest <- expr`) | `u <- u` | **OK** |
| | `s <- s` | **OK** |
| | `s <- u` | **OK** (conversión implícita permitida por especificación; en 8 bits valores de 128 a 255 se reinterpretan en complemento a dos, sin ampliar el ancho de bits) |
| | `u <- s` | **ERROR** (rechazado por especificación) |
| **Comparación relacional** (`==`, `!=`, `<`, `<=`, `>`, `>=`) | `s rel s` ó `u rel u` | **OK** (el tipo común determina si el compilador emitirá saltos con signo o sin signo) |
| | `s rel u` ó `u rel s` | **ERROR** (incompatibilidad de tipos en el análisis semántico: con operandos mixtos el compilador no tiene una regla unívoca para emitir saltos con signo `BLT`/`BGE` frente a saltos sin signo `BLO`/`BHS`) |

> **Nota sobre el tipado de literales numéricos:**
> * Un literal negativo (ej. `-1`, `-50`, `-128`) es siempre `s` (`signed`).
> * Un literal en el rango $128$ a $255$ (ej. `200`, `0xFF`) es siempre `u` (`unsigned`), ya que excede el límite positivo de $127$ en 8 bits con signo.
> * Un literal en el rango $0$ a $127$ (ej. `0`, `10`, `0x0F`) cabe en ambos formatos: al operar con una variable en `+`, `-` o `=` puede adoptar el tipo de dicha variable (y si está en una operación lógica bit a bit con `s` o sin contexto, debe definirse una convención clara; para los ejercicios siguientes asumiremos que un literal en $[0, 127]$ adopta el tipo del otro operando en `+`/`-` y en asignaciones, y se considera `u` por defecto si no hay contexto `s`).
> * Cualquier literal $< -128$ o $> 255$ produce un **ERROR de desbordamiento de rango de 8 bits**.

#### Actividad 4.3.1: Diseño de la Tabla de Símbolos Global
Responde a las siguientes preguntas de diseño para implementar tu Tabla de Símbolos:

1. ¿Qué campos mínimos debe almacenar cada entrada de una variable en la tabla de símbolos global?
   > *Respuesta:* 
2. ¿Deberías registrar también las etiquetas de los `goto` en la tabla de símbolos (o en una tabla auxiliar de etiquetas)? ¿Por qué necesitas un campo booleano como `definida` (`sí`/`no`) cuando existe un `goto` hacia adelante?
   > *Respuesta:* 
3. ¿En qué momento exacto del compilado puedes detectar que un `goto L_X` apunta a una etiqueta que nunca fue definida en el archivo?
   > *Respuesta:* 

#### Actividad 4.3.2: Matriz exhaustiva de combinaciones
Completa cada espacio indicando el tipo resultante (`s`, `u`), `OK`, o `ERROR`.

**A. Operaciones aritméticas (`+`, `-`):**
1. `s + s` $\rightarrow$ ______
2. `u + u` $\rightarrow$ ______
3. `s + u` $\rightarrow$ ______
4. `u - s` $\rightarrow$ ______
5. `u - u` $\rightarrow$ ______
6. `s - s` $\rightarrow$ ______

**B. Operaciones lógicas bit a bit (`AND`, `OR`, `XOR`):**
7. `s AND s` $\rightarrow$ ______
8. `s AND u` $\rightarrow$ ______
9. `u OR s` $\rightarrow$ ______
10. `u OR u` $\rightarrow$ ______
11. `s XOR s` $\rightarrow$ ______
12. `u XOR s` $\rightarrow$ ______

**C. Asignaciones (`destino <- expresión`):**
13. `u <- u` $\rightarrow$ ______
14. `s <- s` $\rightarrow$ ______
15. `s <- u` $\rightarrow$ ______
16. `u <- s` $\rightarrow$ ______

#### Actividad 4.3.3: Expresiones compuestas y trazado paso a paso
Dadas las declaraciones globales:
```text
u a, b;
s x, y;
```
Evalúa cada instrucción de adentro hacia afuera (anotando el tipo de cada subexpresión) e indica el resultado final (`OK` o `ERROR` y por qué):

1. `a = (x AND b) + a;`
   * Tipo de `(x AND b)`: ______
   * Tipo de `(x AND b) + a`: ______
   * Asignación a `a (u)`: ______ | **Motivo:** ______________________________
2. `x = (a + b) XOR y;`
   * Tipo de `(a + b)`: ______
   * Tipo de `(a + b) XOR y`: ______
   * Asignación a `x (s)`: ______ | **Motivo:** ______________________________
3. `a = (x + y) AND (x - y);`
   * Tipo de `(x + y)`: ______ | Tipo de `(x - y)`: ______
   * Tipo del `AND`: ______
   * Asignación a `a (u)`: ______ | **Motivo:** ______________________________
4. `y = (x OR y) + a;`
   * Tipo de `(x OR y)`: ______
   * Tipo de `(x OR y) + a`: ______
   * Resultado final: ______ | **Motivo:** ______________________________
5. `b = (x OR a) - (y AND b);`
   * Tipo de `(x OR a)`: ______ | Tipo de `(y AND b)`: ______
   * Tipo de la resta: ______
   * Asignación a `b (u)`: ______ | **Motivo:** ______________________________
6. `a = x + -5;`
   * Tipo de `x + -5`: ______
   * Asignación a `a (u)`: ______ | **Motivo:** ______________________________

#### Actividad 4.3.4: Auditoría semántica de miniprogramas
Encuentra todos los errores semánticos presentes en los siguientes fragmentos e indica la línea y la causa exacta de cada error.

**Miniprograma A:**
```text
1: u contador = 0;
2: s delta = -10;
3: u contador = 5;
4: s resultado = contador + delta;
5: contador = total + 1;
```
* **Errores encontrados:**
  * Línea ___: ____________________________________________________________
  * Línea ___: ____________________________________________________________
  * Línea ___: ____________________________________________________________

**Miniprograma B:**
```text
1: u mascara = 0x0F;
2: s valor = -20;
3: u salida;
4: salida = valor OR -1;
5: if valor < mascara goto FIN;
6: goto NO_EXISTE;
7: FIN:
```
* **Errores encontrados:**
  * Línea ___: ____________________________________________________________
  * Línea ___: ____________________________________________________________
  * Línea ___: ____________________________________________________________

---

## Sección 5. Generación de código intermedio de tres direcciones (TAC)

> **Nota pedagógica:** Esta sección te enseña a transformar expresiones complejas y estructuras de control en instrucciones atómicas muy cercanas al lenguaje máquina, pero todavía independientes de los registros del procesador 68HC11.

### 5.1 Introducción conceptual

**¿Qué es el Código de Tres Direcciones (TAC)?**  
Es una representación lineal del programa donde cada instrucción realiza como máximo una sola operación elemental y utiliza a lo sumo tres operandos (dos fuentes y un destino):
```text
destino = operando1 op operando2
```

Por ejemplo, una expresión de alto nivel como `r = a + b * c` no se ejecuta de un golpe en un procesador de 8 bits; el código intermedio la "aplana" en pasos atómicos usando variables temporales (`t1`, `t2`, ...):
```text
t1 = b * c
t2 = a + t1
r = t2
```

**¿Por qué los temporales deben ser tipados?**  
En nuestro proyecto, cada temporal (`t1`, `t2`, ...) debe registrar el tipo inferido en el análisis semántico (`u` o `s`). Por ejemplo:
```text
t1 (u) = x AND a
```
Esto es indispensable por dos razones:
1. Permite verificar la compatibilidad si ese temporal participa después en una suma, resta o asignación.
2. En una comparación condicional (`if t1 < t2 goto L1`), el traductor a ensamblador 68HC11 necesita saber si `t1` y `t2` son `signed` o `unsigned` para elegir la instrucción de salto de CPU correcta (`BLT` vs. `BLO`).

**Etiquetas y control de flujo (saltos hacia adelante y hacia atrás)**  
En TAC no existen bloques `{ ... }`, `if-else` ni bucles `while`; todo el control de flujo se expresa únicamente con:
* **Definición de etiqueta:** `L1:`
* **Salto incondicional:** `goto L1`
* **Salto condicional:** `if op1 rel op2 goto L1`

Observa los dos tipos de saltos:
* **Salto hacia atrás:** el `goto` apunta a una etiqueta que apareció *antes* en el código. Es la base de los bucles.
* **Salto hacia adelante:** el `goto` apunta a una etiqueta que aparecerá *después* en el código. Se usa para saltar bloques de instrucciones (como en un `if` o para salir de un bucle). En la tabla de símbolos/etiquetas, esto implica que el nombre de la etiqueta puede aparecer antes de su definición `L1:`.

**Desacoplamiento del hardware**  
Al generar TAC primero, el *frontend* (Flex + Bison + Semántico) no necesita saber nada sobre acumuladores (`A`, `B`), memoria RAM (`ORG $0000`) ni mnemónicos del 68HC11. Si mañana quisieras compilar este mismo lenguaje para ARM o RISC-V, solo cambiarías la última etapa (el traductor de TAC a ensamblador).

### 5.2 Ejercicios guiados generales (Conceptos universales)
Resuelve primero estos ejercicios generales para dominar la descomposición en instrucciones de tres direcciones.

**Ejercicio 5.1: Expresión aritmética simple (con precedencia)**  
Descompón `res = a + b * c - d` respetando la precedencia habitual (`*` antes que `+` y `-`, y asociatividad izquierda entre `+` y `-`):
```text
t1 = 
t2 = 
t3 = 
res = 
```

**Ejercicio 5.2: Expresión con paréntesis**  
Descompón `z = (a + b) * (c - d) + e`:
```text
t1 = 
t2 = 
t3 = 
t4 = 
z = 
```

**Ejercicio 5.3: Estructura condicional `if / else`**  
Traduce el siguiente bloque de alto nivel a código de tres direcciones usando etiquetas `L1` y `L2`:
```c
if (x > 10) {
    y = x + 1;
} else {
    y = x - 1;
}
```
*Pista: Si la condición es verdadera salta a la rama `then` (o invierte la condición para saltar a la rama `else`), y recuerda evitar que la rama `then` "caiga" dentro de la rama `else`.*
```text




```

**Ejercicio 5.4: Bucle `while` y dirección de saltos**  
Traduce el siguiente bucle a código de tres direcciones usando etiquetas `L_INICIO` y `L_FIN`:
```c
while (i < n) {
    suma = suma + i;
    i = i + 1;
}
```
```text





```
* ¿Qué instrucción de tu traducción es un **salto hacia adelante**? __________________________
* ¿Qué instrucción es un **salto hacia atrás**? __________________________

### 5.3 Aplicación al proyecto: TAC tipado para el lenguaje de 8 bits
Para todos los ejercicios siguientes, utiliza el formato estándar de TAC tipado:
* Declaración/asignación con temporal: `t1 (u) = a + b` y luego `r = t1`
* Salto condicional anotado con el tipo de comparación: `if a < b (u) goto L1`
* Etiqueta: `L1:` y salto directo: `goto L2`

**Ejercicio 5.5: Declaraciones e inicialización**  
Traduce el siguiente fragmento a TAC indicando el tipo de cada temporal:
```text
u a = 10;
u b = 0x05;
u c = a + b;
```
```text




```

**Ejercicio 5.6: Expresión aritmética con negativos**  
Traduce el siguiente fragmento a TAC indicando el tipo de cada temporal:
```text
s x = -4;
s y = 12;
s z = x - y + -2;
```
```text





```

**Ejercicio 5.7: Expresión combinada aritmético-lógica con mezcla de tipos**  
Traduce el siguiente fragmento a TAC indicando cuidadosamente el tipo (`s` o `u`) de cada temporal según las reglas semánticas del proyecto (asume que `AND`, `OR`, `XOR` tienen menor precedencia que `+` y `-`, y que los paréntesis mandan):
```text
s a = -5;
u mask = 0x0F;
u base = 20;
u res = (a AND mask) + base;
```
```text






```
* **Pregunta de control:** ¿Por qué la suma con `base (u)` NO produjo error semántico a pesar de que `a` es `signed`?
  > *Respuesta:* 

**Ejercicio 5.8: Salto condicional con operador relacional (`unsigned`)**  
Traduce el siguiente fragmento a TAC anotando el tipo de la comparación:
```text
u limite = 100;
u actual = 0x20;
if actual >= limite goto TOPE;
actual = actual + 1;
TOPE:
```
```text






```

**Ejercicio 5.9: Pequeño bucle contador con variables `signed`**  
Traduce el siguiente fragmento a TAC indicando el tipo de cada temporal y de la comparación relacional:
```text
s i = -3;
s acc = 0;
CICLO:
if i == 0 goto FIN;
acc = (acc + i) XOR -1;
i = i + 1;
goto CICLO;
FIN:
```
```text









```

---

## Sección 6. Conversión de código intermedio a ensamblador 68HC11

En la etapa final del compilador, un traductor recorre las instrucciones de tu Código de Tres Direcciones (TAC) y emite código ensamblador para el microcontrolador **Motorola 68HC11**.

### 6.1 Referencia práctica del 68HC11 para el miniproyecto

1. **Mapa de memoria y directivas:**
   * `ORG $0000`: inicia la sección de variables en RAM (página directa). Aquí se reservan tanto las variables globales como los temporales necesarios.
   * `nombre RMB 1`: reserva 1 byte (8 bits) en RAM para la variable o temporal.
   * `ORG $C000`: inicia la sección de código ejecutable.
2. **Notación de constantes en ensamblador 68HC11:**
   * Modo inmediato usa `#`.
   * Hexadecimal usa `$` (ej. `0x0F` del lenguaje fuente se traduce a `#$0F` o en binario `#%00001111`).
   * Un negativo de 8 bits en complemento a dos se representa como su byte equivalente (ej. `-1` equivale a `#%11111111` o `#$FF`; `-5` equivale a `#%11111011` o `#$FB`).
3. **Instrucciones básicas usando el Acumulador A (8 bits):**
   * `CLR var` $\rightarrow$ pone a 0 el byte de memoria `var`.
   * `LDAA op` $\rightarrow$ carga en `A` un inmediato (`#val`) o una variable (`var`).
   * `STAA var` $\rightarrow$ guarda el contenido de `A` en la variable `var`.
   * `ADDA op` / `SUBA op` $\rightarrow$ suma / resta `op` al acumulador `A`.
   * `ANDA op` / `ORAA op` / `EORA op` $\rightarrow$ operaciones bit a bit `AND`, `OR`, `XOR` sobre `A`.
   * `CMPA op` $\rightarrow$ compara `A` con `op` evaluando internamente la resta `A - op` sin modificar el contenido de `A`, actualizando únicamente las banderas de condición (`N`, `Z`, `V`, `C`).
   * `JMP etiqueta` (o `BRA etiqueta`) $\rightarrow$ salto incondicional.
4. **Cómo funciona `CMPA` y por qué importa el orden de carga (`LDAA` seguido de `CMPA`):**
   * Al ejecutar `LDAA op1` seguido de `CMPA op2`, el procesador calcula `op1 - op2` (es decir, `A - operando`) sin alterar `A`. Las banderas resultantes reflejan exactamente la relación de `op1` respecto a `op2`:
     * Por ejemplo, para `if a < b` debes cargar primero `a` (`LDAA a`) y luego comparar contra `b` (`CMPA b`) para que el salto (`BLO` o `BLT`) evalúe $a - b < 0$.
     * Si invirtieras el orden (`LDAA b` seguido de `CMPA a`), el 68HC11 evaluaría $b - a$, invirtiendo el sentido de la comparación (se comportaría como $b < a$, es decir, $a > b$).
5. **Saltos condicionales tras `CMPA`: la diferencia vital entre `signed` y `unsigned`:**

| Operador relacional | Salto si operandos son `signed` (`s`) | Salto si operandos son `unsigned` (`u`) |
| :---: | :--- | :--- |
| `==` | `BEQ etiqueta` | `BEQ etiqueta` |
| `!=` | `BNE etiqueta` | `BNE etiqueta` |
| `<` | `BLT etiqueta` *(Branch if Less Than)* | `BLO etiqueta` *(Branch if Lower)* |
| `<=` | `BLE etiqueta` *(Branch if Less or Equal)* | `BLS etiqueta` *(Branch if Lower or Same)* |
| `>` | `BGT etiqueta` *(Branch if Greater Than)* | `BHI etiqueta` *(Branch if Higher)* |
| `>=` | `BGE etiqueta` *(Branch if Greater or Equal)* | `BHS etiqueta` *(Branch if Higher or Same)* |

### 6.2 Ejemplos comparativos en tres bloques

#### Ejemplo 1: Declaración e inicialización a cero
* **Código original:**
```text
u var1 = 0;
```
* **Código intermedio (3 direcciones):**
```text
t1 (u) = 0
var1 = t1
```
* **Ensamblador 68HC11:**
```assembly
        ORG $0000
var1    RMB 1

        ORG $C000
        CLR var1
```
*(Nota: cuando se asigna directamente la constante `0` a una variable, el traductor puede optimizar `LDAA #0` + `STAA var1` por la instrucción directa `CLR var1`.)*

#### Ejemplo 2: Asignación con literal hexadecimal (conversión a binario) y copia
* **Código original:**
```text
u mascara = 0x0F;
u copia = mascara;
```
* **Código intermedio (3 direcciones):**
```text
t1 (u) = 0x0F
mascara = t1
copia = mascara
```
* **Ensamblador 68HC11:**
```assembly
        ORG $0000
mascara RMB 1
copia   RMB 1

        ORG $C000
        LDAA #%00001111   ; 0x0F convertido a binario (equivalente a #$0F)
        STAA mascara
        LDAA mascara
        STAA copia
```

#### Ejemplo 3: Operación aritmética y lógica bit a bit
* **Código original:**
```text
u a = 10;
u b = 0x03;
u r = (a + 5) AND b;
```
* **Código intermedio (3 direcciones):**
```text
t1 (u) = 10
a = t1
t2 (u) = 0x03
b = t2
t3 (u) = a + 5
t4 (u) = t3 AND b
r = t4
```
* **Ensamblador 68HC11:**
```assembly
        ORG $0000
a       RMB 1
b       RMB 1
r       RMB 1
t3      RMB 1

        ORG $C000
        LDAA #%00001010   ; 10 en binario
        STAA a
        LDAA #%00000011   ; 0x03 en binario
        STAA b
        LDAA a
        ADDA #%00000101   ; + 5
        STAA t3           ; t3 = a + 5
        LDAA t3
        ANDA b            ; t4 = t3 AND b
        STAA r            ; r = t4
```

#### Ejemplo 4: Salto condicional (`unsigned` vs. `signed`)
Observa cómo el mismo operador `<` genera una instrucción de salto distinta según el tipo registrado en el TAC:

* **Caso A (`unsigned`):**
  * **Código original:** `if a < b goto MENOR;` (con `u a, b;`)
  * **Código intermedio:** `if a < b (u) goto MENOR`
  * **Ensamblador 68HC11:**
```assembly
        LDAA a
        CMPA b            ; Evalúa A - b (a - b) sin modificar A
        BLO MENOR         ; Salto SIN SIGNO (<)
```

* **Caso B (`signed`):**
  * **Código original:** `if x < y goto MENOR;` (con `s x, y;`)
  * **Código intermedio:** `if x < y (s) goto MENOR`
  * **Ensamblador 68HC11:**
```assembly
        LDAA x
        CMPA y            ; Evalúa A - y (x - y) sin modificar A
        BLT MENOR         ; Salto CON SIGNO (<)
```

### 6.3 Ejercicios prácticos de traducción manual
Traduce manualmente los siguientes fragmentos completando el **Código Intermedio** (si falta) y el bloque de **Ensamblador 68HC11** (incluyendo `ORG $0000`, `RMB 1` y `ORG $C000`). Puedes expresar los literales inmediatos en binario (`#%...`) o hexadecimal (`#$...`).

#### Ejercicio 6.1: Resta entre variables `signed`
* **Código original:**
```text
s a = 15;
s b = -2;
s r = a - b;
```
* **Código intermedio (3 direcciones):**
```text





```
* **Ensamblador 68HC11:**
```assembly








```

#### Ejercicio 6.2: Operación `XOR` con máscara hexadecimal
* **Código original:**
```text
u dato = 0x5A;
u inv = dato XOR 0xFF;
```
* **Código intermedio (3 direcciones):**
```text
t1 (u) = 0x5A
dato = t1
t2 (u) = dato XOR 0xFF
inv = t2
```
* **Ensamblador 68HC11:**
```assembly







```

#### Ejercicio 6.3: Salto condicional y diferenciación de signo
* **Código original:** *(supón `s x, y;` ya inicializadas)*
```text
if x >= y goto MAYOR_O_IGUAL;
x = 0;
MAYOR_O_IGUAL:
```
* **Código intermedio (3 direcciones):**
```text
if x >= y (s) goto MAYOR_O_IGUAL
t1 (s) = 0
x = t1
MAYOR_O_IGUAL:
```
* **Ensamblador 68HC11 (solo sección de código `ORG $C000`):**
```assembly





```
* **Pregunta de cierre:** Si `x` e `y` hubieran sido declaradas como `unsigned` (`u`), ¿qué única instrucción del ensamblador anterior tendría que cambiar y por cuál?
  > *Respuesta:* 

---

## Sección 7. Solucionario y retroalimentación

> **Cómo usar esta sección:** Compara tus respuestas con las soluciones propuestas. En ejercicios de diseño abierto (como nombres de tokens o estrategias de recuperación) tu solución es válida si cumple los criterios técnicos explicados aquí.

### Solucionario Sección 2: Análisis léxico (Flex)

#### 2.1 Inventario de tokens y expresiones regulares (guía de referencia):
* **Palabras reservadas (`signed`, `unsigned`, `if`, `goto`, `AND`, `OR`, `XOR`):** patrones literales exactos según la sintaxis elegida. No requieren valor semántico adicional (basta el tipo de token), salvo si agrupas todos los relacionales en un solo token.
* **Identificadores:** `[a-zA-Z_][a-zA-Z0-9_]*`. Atributo semántico: cadena de texto con el nombre del lexema (para consultar/insertar en la Tabla de Símbolos).
* **Literal decimal no negativo:** `[0-9]+`. Atributo semántico: valor numérico (o cadena + base para validar rango de 8 bits).
* **Literal decimal negativo:** si se reconoce en léxico, `-[0-9]+` (ver pregunta 2 sobre sus riesgos). Atributo semántico: valor numérico negativo.
* **Literal hexadecimal:** `0[xX][0-9a-fA-F]+` (o `0x[0-9a-fA-F]+` si exige `x` minúscula). Atributo semántico: cadena/valor convertido de base 16 para validar rango $[0, 255]$.
* **Operadores relacionales:** `==`, `!=`, `<=`, `>=`, `<`, `>`. Atributo semántico: código del operador si se agrupan en un solo token `OP_REL`, o sin atributo si cada uno tiene su propio token.

#### 2.2 Respuestas a preguntas guiadas:
1. **Prioridad de palabras reservadas:** Flex aplica dos reglas: (a) coincidencia más larga (*longest match*), y (b) en caso de empate en longitud, gana la regla declarada primero en el archivo. Por ello, las palabras reservadas deben colocarse **antes** de la regla general de identificadores.
2. **Problema del signo menos (`-`):** Si el léxico reconoce `-[0-9]+` como un solo token `NUM_NEG`, entonces `b-5` se tokenizará como `ID("b")` seguido de `NUM_NEG(-5)` (¡faltando el operador resta!), lo cual provocará un error sintáctico falso. **Solución recomendada:** emitir siempre `-` como token independiente `OP_MENOS` en el léxico y manejar el signo negativo unario en la gramática de Bison (p. ej., `OP_MENOS NUM_DEC`), o exigir espacios (menos amigable para el usuario).
3. **Hexadecimales mal formados (`0x`, `0x1G`) y orden de reglas en Flex:** En Flex prevalece primero la coincidencia más larga (*longest match*) y, solo en caso de empate de longitud, el orden en el archivo. Por ello, si agregas una regla de error como `0[xX][0-9a-zA-Z_]*`, debes respetar cuidadosamente dos condiciones:
   * Colocar la regla válida (`0[xX][0-9a-fA-F]+`) **ANTES** de la regla de error (`0[xX][0-9a-zA-Z_]*`). Así, ante un literal válido como `0x1A` (donde ambas reglas empatan con longitud 4), gana la regla válida por aparecer primero.
   * Aprovechar *longest match* para capturar errores completos: ante `0x1G`, la regla de error consume los 4 caracteres completos (venciendo a `0x1` de longitud 3) y evita que se parta en `0x1 + G`. Del mismo modo, ante `0x` sin dígitos, la regla de error consume 2 caracteres completos (venciendo a la regla decimal `0` de longitud 1) y evita que se divida en `0 + ID("x")`. Además, como comienza por `0`, nunca interfiere con identificadores válidos (que inician con letra o `_`).
4. **Rango de 8 bits (`300`, `-200`):** Es mejor aceptarlos léxicamente como números válidos y validar el rango ($-128$ a $255$) en la etapa semántica (o al convertir el valor), para emitir un mensaje de error mucho más descriptivo (*"constante fuera de rango de 8 bits"*) en lugar de un confuso *"error léxico"*.
5. **Recuperación de errores léxicos:** Se coloca una regla comodín `.` al final que atrape cualquier carácter no reconocido, imprima el mensaje con número de línea y columna, incremente un contador global de errores (`errores_lexicos++`) y no aborte el escaneo (sigue leyendo el resto del archivo). Al terminar el análisis, si `errores_lexicos > 0`, el compilador **no** debe generar código intermedio ni ensamblador.

---

### Solucionario Sección 3: Análisis sintáctico (Bison)

#### 3.1 Estructura general:
1. **Opción A vs. Opción B:** La **Opción A** (bloque de declaraciones globales arriba, seguido de sentencias) simplifica el diseño y refleja el modelo de memoria estática (`ORG $0000` seguido de `ORG $C000`). La Opción B es también válida siempre que se siga exigiendo declarar una variable antes de usarla.
2. **Recursividad izquierda:** En analizadores ascendentes LALR como Bison, se debe usar **recursividad izquierda** (`lista -> lista sentencia`), ya que reduce cada elemento inmediatamente manteniendo un tamaño de pila constante ($O(1)$). La recursividad derecha acumula todas las sentencias en la pila antes de empezar a reducir ($O(n)$), pudiendo desbordarla en programas largos.
3. **Declaraciones con inicialización:** Permitir tanto `tipo ID;` como `tipo ID = expr;` (o `tipo ID = literal;`) hace el lenguaje más práctico; en la gramática simplemente son dos alternativas para la producción de `declaracion`.

#### 3.2 Precedencia y asociatividad (orden recomendado de mayor a menor en los 8 niveles):
1. **Paréntesis `(expr)`** – Agrupación (máxima prioridad).
2. **Menos unario `-` (si se maneja en Bison)** – Asociatividad **Derecha** (ej. `-a`, si se permite).
3. **Aritméticos `+`, `-`** – Asociatividad **Izquierda**.
4. **Bit a bit `AND`** – Asociatividad **Izquierda**.
5. **Bit a bit `XOR`** – Asociatividad **Izquierda**.
6. **Bit a bit `OR`** – Asociatividad **Izquierda** *(Nota: también es válido dar la misma precedencia a `AND`, `OR` y `XOR` si se documenta; aquí se sigue la jerarquía clásica de C: `AND` > `XOR` > `OR`)*.
7. **Relacionales (`==`, `!=`, `<`, `<=`, `>`, `>=`)** – **No asociativos** (`%nonassoc` en Bison impide encadenamientos directos sin paréntesis como `a < b < c` dentro de una misma regla; sin embargo, como se destaca en 3.3.1, separar los relacionales en un no terminal dedicado `condicion` es un diseño aún más limpio porque impide mezclar comparaciones dentro de expresiones aritméticas).
8. **Asignación `=`** – Asociatividad **Derecha** (o bien restringida a nivel de sentencia `ID = expr;` fuera de las expresiones generales).

* **Verificación de `a - b - c`:** Si $a=10$, $b=3$, $c=2$, con asociatividad izquierda $(10 - 3) - 2 = 5$ (correcto). Con asociatividad derecha sería $10 - (3 - 2) = 9$ (incorrecto).

#### 3.3 Ambigüedades y frontera sintaxis-semántica:
1. **Saltos condicionales sin ambigüedad:** Separar las expresiones aritmético-lógicas (`expr`) de la categoría gramatical de condición (`condicion -> expr op_rel expr`) e invocar `condicion` únicamente dentro de la regla del `goto` condicional. Esto es más robusto que limitarse a `%nonassoc`, ya que evita por construcción tanto el encadenamiento (`a < b < c`) como mezclas indeseadas con operadores aritméticos (`(b < c) + 1`).
2. **Etiqueta vs. Asignación:** Con 1 token de anticipación (*lookahead*), tras leer `ID`, si el siguiente token es `:` el *parser* sabe que es una definición de etiqueta; si es `=` sabe que es una asignación. Sin `:` (o sin una palabra clave como `label`), habría ambigüedad o conflictos *shift/reduce*.
3. **Tres errores válidos sintácticamente pero inválidos semánticamente:** (a) Usar una variable no declarada; (b) Sumar una variable `signed` con una `unsigned`; (c) Saltar con `goto` a una etiqueta que nunca fue declarada en el programa (también cuenta: redeclarar una variable, o asignar `u <- s`).

---

### Solucionario Sección 4: Análisis semántico

#### 4.2 Ejercicios conceptuales generales (`int`, `float`, `char`):
* **4.1 (`i + j`):** `int`. Suma de dos `int` produce `int`.
* **4.2 (`i + f`):** `float`. Regla A: `int` se promueve a `float` al operar con `float`.
* **4.3 (`(i + j) * f`):** `(i + j)` es `int`; luego `int * float` $\rightarrow$ `float`.
* **4.4 (`f = i + j`):** Lado derecho es `int`; asignación `float <- int` **OK** (promoción permitida según Regla B).
* **4.5 (`i = f + 2`):** Lado derecho es `float` (`float + int`); asignación `int <- float` $\rightarrow$ **ERROR** (posible truncamiento de decimales).
* **4.6 (`g = (c + i) * f`):** **ERROR**. En la subexpresión `(c + i)` se intenta sumar `char` con `int`, lo cual viola la Regla A.
* **4.7 (`i = k + 1`):** **ERROR**. La variable `k` no está declarada en la Tabla de Símbolos.

#### 4.3.1 Diseño de Tabla de Símbolos:
1. **Campos para variables:** `nombre` (identificador), `tipo` (`signed` o `unsigned`), `linea_declaracion` (útil para mensajes de error) y opcionalmente una bandera de `inicializada`/`usada`.
2. **Etiquetas y campo `definida`:** Sí, deben registrarse. Cuando aparece `goto L1;` antes de `L1:`, se inserta `L1` en la tabla con `definida = falso`. Cuando más tarde se encuentra `L1:`, se marca `definida = verdadero` (y si ya era `verdadero`, se reporta error de etiqueta duplicada).
3. **Detección de etiquetas inexistentes:** Al finalizar el recorrido completo del archivo fuente (fin de archivo / `EOF`), recorriendo la tabla de etiquetas y verificando si alguna quedó con `definida == falso`.

#### 4.3.2 Matriz exhaustiva:
* **A. Aritmética:** (1) `s` | (2) `u` | (3) `ERROR` | (4) `ERROR` | (5) `u` | (6) `s`.
* **B. Bit a bit:** (7) `s` | (8) `u` | (9) `u` | (10) `u` | (11) `s` | (12) `u`.
* **C. Asignaciones:** (13) `OK` | (14) `OK` | (15) `OK` | (16) `ERROR`.

#### 4.3.3 Expresiones compuestas (`u a, b; s x, y;`):
1. `a = (x AND b) + a;` $\rightarrow$ `(x AND b)` es `u` (mezcla con `u`); `u + a(u)` es `u`; `a(u) <- u` es **OK**.
2. `x = (a + b) XOR y;` $\rightarrow$ `(a + b)` es `u`; `u XOR y(s)` es `u`; `x(s) <- u` es **OK** (la especificación permite `s <- u` reinterpretando los 8 bits si el resultado supera 127).
3. `a = (x + y) AND (x - y);` $\rightarrow$ `(x + y)` es `s`; `(x - y)` es `s`; `s AND s` es `s`; `a(u) <- s` es **ERROR** (se rechaza `u <- s`).
4. `y = (x OR y) + a;` $\rightarrow$ `(x OR y)` es `s`; `s + a(u)` es **ERROR** (la suma exige operandos del mismo tipo).
5. `b = (x OR a) - (y AND b);` $\rightarrow$ `(x OR a)` es `u`; `(y AND b)` es `u`; `u - u` es `u`; `b(u) <- u` es **OK**.
6. `a = x + -5;` $\rightarrow$ `-5` es `s`; `x(s) + s` es `s`; `a(u) <- s` es **ERROR** (se rechaza `u <- s`).

#### 4.3.4 Auditoría de miniprogramas:
* **Miniprograma A:**
  * **Línea 3:** Redeclaración de la variable global `contador`.
  * **Línea 4:** Error de tipos en suma (`contador` es `u` y `delta` es `s`; `+` exige tipos iguales).
  * **Línea 5:** Uso de variable no declarada (`total`).
* **Miniprograma B:**
  * **Línea 4:** `valor (s) OR -1 (s)` produce `s`; al asignarlo a `salida (u)` ocurre error `u <- s`.
  * **Línea 5:** Error de incompatibilidad de tipos en comparación relacional entre `valor (s)` y `mascara (u)`, lo que impide al compilador determinar si debe emitir un salto con signo (`BLT`) o sin signo (`BLO`).
  * **Línea 6:** Salto `goto NO_EXISTE` hacia una etiqueta que nunca fue definida en el programa.

---

### Solucionario Sección 5: Código intermedio de tres direcciones (TAC)

#### 5.2 Ejercicios generales:
* **Ejercicio 5.1 (`res = a + b * c - d`):**
```text
t1 = b * c
t2 = a + t1
t3 = t2 - d
res = t3
```
* **Ejercicio 5.2 (`z = (a + b) * (c - d) + e`):**
```text
t1 = a + b
t2 = c - d
t3 = t1 * t2
t4 = t3 + e
z = t4
```
* **Ejercicio 5.3 (`if / else`):** *(una de dos variantes equivalentes)*
```text
if x > 10 goto L1
t1 = x - 1
y = t1
goto L2
L1:
t2 = x + 1
y = t2
L2:
```
*(También es correcto negar la condición: `if x <= 10 goto L_ELSE`, ejecutar `y = x + 1`, hacer `goto L_FIN`, y luego `L_ELSE:`.)*

* **Ejercicio 5.4 (`while`):**
```text
L_INICIO:
if i >= n goto L_FIN
t1 = suma + i
suma = t1
t2 = i + 1
i = t2
goto L_INICIO
L_FIN:
```
  * **Salto hacia adelante:** `if i >= n goto L_FIN` (sale del bucle saltando hacia una etiqueta posterior).
  * **Salto hacia atrás:** `goto L_INICIO` (regresa a evaluar la condición al inicio del ciclo).

#### 5.3 Aplicación al proyecto (TAC tipado):
* **Ejercicio 5.5:**
```text
t1 (u) = 10
a = t1
t2 (u) = 0x05
b = t2
t3 (u) = a + b
c = t3
```
* **Ejercicio 5.6:**
```text
t1 (s) = -4
x = t1
t2 (s) = 12
y = t2
t3 (s) = x - y
t4 (s) = t3 + -2
z = t4
```
* **Ejercicio 5.7:**
```text
t1 (s) = -5
a = t1
t2 (u) = 0x0F
mask = t2
t3 (u) = 20
base = t3
t4 (u) = a AND mask
t5 (u) = t4 + base
res = t5
```
  * **Pregunta de control:** Porque `a (s) AND mask (u)` produce un temporal `t4` de tipo `unsigned` (`u`) (en operaciones bit a bit basta un operando `u` para que el resultado sea `u`). Al llegar a la suma `t4 + base`, ambos operandos son `u`, cumpliendo la regla de la suma.
* **Ejercicio 5.8:**
```text
t1 (u) = 100
limite = t1
t2 (u) = 0x20
actual = t2
if actual >= limite (u) goto TOPE
t3 (u) = actual + 1
actual = t3
TOPE:
```
* **Ejercicio 5.9:**
```text
t1 (s) = -3
i = t1
t2 (s) = 0
acc = t2
CICLO:
if i == 0 (s) goto FIN
t3 (s) = acc + i
t4 (s) = t3 XOR -1
acc = t4
t5 (s) = i + 1
i = t5
goto CICLO
FIN:
```

---

### Solucionario Sección 6: Conversión a ensamblador 68HC11

#### Ejercicio 6.1: Resta entre variables `signed`
* **Código intermedio:**
```text
t1 (s) = 15
a = t1
t2 (s) = -2
b = t2
t3 (s) = a - b
r = t3
```
* **Ensamblador 68HC11:**
```assembly
        ORG $0000
a       RMB 1
b       RMB 1
r       RMB 1

        ORG $C000
        LDAA #%00001111   ; 15 en binario (o #$0F)
        STAA a
        LDAA #%11111110   ; -2 en complemento a dos de 8 bits (o #$FE)
        STAA b
        LDAA a
        SUBA b            ; r = a - b
        STAA r
```
*(Nota: $-2$ en 8 bits es $256 - 2 = 254 = \text{FE}_{16} = 11111110_2$.)*

#### Ejercicio 6.2: Operación `XOR` con máscara hexadecimal
* **Ensamblador 68HC11:**
```assembly
        ORG $0000
dato    RMB 1
inv     RMB 1

        ORG $C000
        LDAA #%01011010   ; 0x5A en binario (o #$5A)
        STAA dato
        LDAA dato
        EORA #%11111111   ; XOR con 0xFF (o #$FF)
        STAA inv
```

#### Ejercicio 6.3: Salto condicional y diferenciación de signo
* **Ensamblador 68HC11:**
```assembly
        ORG $C000
        LDAA x
        CMPA y              ; Evalúa A - y (x - y) sin modificar A
        BGE MAYOR_O_IGUAL   ; Salto CON SIGNO (>=)
        CLR x               ; x = 0
MAYOR_O_IGUAL:
```
* **Respuesta a la pregunta de cierre:** Tendría que cambiar únicamente la instrucción de salto condicional `BGE MAYOR_O_IGUAL` (con signo) por `BHS MAYOR_O_IGUAL` (o su sinónimo `BCC`, salto *Branch if Higher or Same* para enteros sin signo).
