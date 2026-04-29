section .data
    filename          db "notas.txt", 0 ; Nombre del archivo con las notas
    config_name       db "config.ini", 0 ; Nombre del archivo de configuración

    msg_error         db "Error: no se pudo abrir archivo", 10 ; Mensaje de error 
    len_error         equ $ - msg_error

    msg_notas         db "Cantidad de notas: " ; Cantidad total de notas leídas.
    len_msg_notas     equ $ - msg_notas

    msg_media         db "Media: "  ; Mensaje de la media
    len_msg_media     equ $ - msg_media

    msg_ordenadas     db "Notas ordenadas:", 10 ; Mensaje de la las notas ordenadas.
    len_msg_ordenadas equ $ - msg_ordenadas

    msg_mediana       db "Mediana: " ; Mensaje de la mediana
    len_msg_mediana   equ $ - msg_mediana

    msg_moda          db "Moda: " ; Mensaje de la moda
    len_msg_moda      equ $ - msg_moda

    msg_desv          db "Desviacion: " ; Mensaje de la desviacion estandar
    len_msg_desv      equ $ - msg_desv

    msg_color         db "COLOR: " ; Mensaje con el color leido del archivo de config
    len_msg_color     equ $ - msg_color

    msg_intervalo     db "INTERVALO: " ; Mensaje con el intervalo leido del archivo de config
    len_msg_intervalo equ $ - msg_intervalo

    msg_caracter      db "CARACTER: " ; Mensaje con el caracter leido del archivo de config
    len_msg_caracter  equ $ - msg_caracter

    msg_histograma    db "Histograma:", 10 ; Mensaje para indicar que inicia el histograma
    len_msg_histograma equ $ - msg_histograma

    dos_puntos_esp    db ": " ; Cadena ": " usada para dar formato a la salida
    len_dos_puntos_esp equ $ - dos_puntos_esp

    guion             db "-" ; Carácter guion, usado para mostrar rangos del tipo 0-25
    punto             db "."  ; Punto decimal,
    salto             db 10 ; Salto de línea ASCII.

    ansi_rojo         db 27, "[31m" ; Secuencia ANSI para cambiar el color del texto a rojo.
    len_ansi_rojo     equ $ - ansi_rojo 
    ansi_verde        db 27, "[32m" ; Secuencia ANSI para cambiar el color del texto a verde.
    len_ansi_verde    equ $ - ansi_verde
    ansi_amarillo     db 27, "[33m" ; Secuencia ANSI para cambiar el color del texto a amarillo.
    len_ansi_amarillo equ $ - ansi_amarillo
    ansi_azul         db 27, "[34m" ; Secuencia ANSI para cambiar el color del texto a azul.
    len_ansi_azul     equ $ - ansi_azul

    ansi_reset        db 27, "[0m" ; Secuencia ANSI para restaurar el color normal de la terminal
    len_ansi_reset    equ $ - ansi_reset

    key_color         db "COLOR:" ; Clave usada para identificar la línea COLOR en config
    len_key_color     equ $ - key_color

    key_intervalo     db "INTERVALO:" ; Clave usada para identificar la línea intervalo en config
    len_key_intervalo equ $ - key_intervalo

    key_caracter      db "CARACTER:" ; Clave usada para identificar la línea caracter en config
    len_key_caracter  equ $ - key_caracter

    diez_double       dq 10.0 ; Se usa para conversión o formateo de decimales.
    dos_double        dq 2.0 ; Se usa al calcular la mediana cuando hay cantidad par de elementos.

    msg_limite db "[Mostrando solo primeras 20 notas...]", 10 ; Mensaje para indicar que solo se muestran 20 notas
    len_msg_limite equ $ - msg_limite



section .bss
    buffer            resb 16384 ; (hasta 16 KB de datosdel archivo de notas)
    config_buffer     resb 1024  ; Buffer para leer el archivo config.ini.

    notas             resd 300  ; Capacidad para 300 notas
    bins              resd 32 ; Cada posición cuenta cuántas notas caen en el rango del hist

    contador          resq 1 ; Contador
    bytes_read        resq 1 ; Guarda cuantos bytes se leyeron del archivo notas
    fd_archivo        resq 1 ; File descriptor del archivo notas

    config_fd         resq 1 ; File descriptor del archivo config
    config_bytes      resq 1 ; Cantidad de bytes leídos del config

    color_cfg         resq 1 ; Valor de COLOR leído del archivo config
    intervalo_cfg     resq 1 ; Valor de INTERVALO leído del archivo config
    caracter_cfg      resb 1 ; Carácter ASCII leído del config para dibujar histograma

    num_buffer        resb 32  ; Buffer auxiliar para convertir números a texto 

section .text
    global _start

_start:

    ; abrir notas.txt 
    mov rax, 2              ; syscall open
    mov rdi, filename       ; puntero al nombre del archivo
    mov rsi, 0              ; modo solo lectura
    syscall
    cmp rax, 0              ; verificar si hubo error
    jl abrir_error          ; si rax < 0 entonces da error
    mov [fd_archivo], rax   ; guardar file descriptor

    ; leer notas.txt
    mov rax, 0              ; syscall read
    mov rdi, [fd_archivo]   ; file descriptor
    mov rsi, buffer         ; dirección del buffer
    mov rdx, 16384          ; cantidad máxima de bytes a leer
    syscall
    mov [bytes_read], rax   ; guardar cantidad de bytes leídos

    ; cerrar notas.txt
    mov rax, 3              ; syscall close
    mov rdi, [fd_archivo]
    syscall
    
    ; iniciar contador 
    mov qword [contador], 0 ; contador de notas = 0

    ; recorrer buffer
    mov rsi, buffer         ; rsi apunta al inicio del buffer
    mov rcx, [bytes_read]   ; rcx = cantidad de bytes leídos

recorrer_buffer:
    cmp rcx, 0              ; Verificar si ya no quedan bytes por procesar
    je fin_recorrido

    mov al, [rsi]           ; Cargar el byte actual del buffer
    cmp al, 10              ; Comparar si el byte actual es un salto de línea ('\n' = 10).
    jne siguiente_byte

    ; Si se encuentra salto de línea, RSI apunta al '\n'.
    ; Copiamos esa dirección a RBX y retrocedemos una posición
    ; para apuntar al último carácter útil de la línea.

    mov rbx, rsi
    dec rbx
    call extraer_nota_final  ; Llamar a la rutina que extrae la nota al final de la línea.
    ; Esa rutina trabaja hacia atrás desde RBX.

siguiente_byte:
    inc rsi            ; Avanzar al siguiente byte del buffer.
    dec rcx            ; Disminuir la cantidad de bytes restantes por procesar.
    jmp recorrer_buffer   ; Repetir el ciclo.

fin_recorrido:
    mov rax, [bytes_read]  ; Revisar si realmente se leyeron bytes.
    cmp rax, 0
    je mostrar_resultados

    mov rbx, buffer ; Calcular la dirección del último byte leído:
    add rbx, rax
    dec rbx
    mov al, [rbx]   ; Cargar el último byte del archivo.
   
    ; Si el archivo termina con salto de línea,
    ; entonces ya se procesó la última línea. 
    ; Si no termina en salto de línea, entonces hay una última que procesar

    cmp al, 10
    je mostrar_resultados

    call extraer_nota_final  ; rutina de extracción de nota.

mostrar_resultados:
    ; Cantidad de notas
    ; Imprime el texto Cantidad de notas
    mov rax, 1
    mov rdi, 1
    mov rsi, msg_notas
    mov rdx, len_msg_notas
    syscall

    mov rax, [contador] ; Cargar en RAX el valor del contador de notas procesadas
    mov rdi, num_buffer ; RDI apunta al buffer donde se convertirá el entero a ASCII
    call entero_a_ascii ; la rutina devuelva en RAX la longitud del texto generado
    mov r8, rax ; Guardar la longitud del número convertido en R8
    
    ; Imprime el valor numérico del contador.
    mov rax, 1 
    mov rdi, 1
    mov rsi, num_buffer
    mov rdx, r8
    syscall
    
    ; Imprimir salto de línea después de la cantidad de notas.
    mov rax, 1
    mov rdi, 1
    mov rsi, salto
    mov rdx, 1
    syscall

    ; Notas originales
    mov r12, 0  ; R12 se usará como índice de recorrido
    mov r13, [contador]   ; R13 se usará como límite de cantidad de notas a mostrar.

; si hay más de 20 notas, limitar
    cmp r13, 20
    jle imprimir_originales

; imprimir mensaje
    mov rax, 1
    mov rdi, 1
    mov rsi, msg_limite
    mov rdx, len_msg_limite
    syscall

    mov r13, 20   ; limitar a 20 notas

imprimir_originales:

    ; bucle para imprimir notas
    cmp r12, r13
    je calcular_media_sse

    mov eax, [notas + r12*4] ; Cargar nota[i], cada nota ocupa 4 bytes
    mov rdi, num_buffer ; Preparar buffer para convertir a ASCII
    call entero_a_ascii  ; Convertir entero a string
    mov r8, rax ; Guardar longitud del número convertido

    ; write(1, num_buffer, longitud)
    mov rax, 1
    mov rdi, 1
    mov rsi, num_buffer
    mov rdx, r8
    syscall

    ; Imprimir salto de línea después de cada nota
    mov rax, 1
    mov rdi, 1
    mov rsi, salto
    mov rdx, 1
    syscall
    
    ; incrementar índice y continuar el loop de impresión
    inc r12
    jmp imprimir_originales

calcular_media_sse:
    cmp r13, 0       ; Verifica si hay notas
    je ordenar_notas ; si no hay notas, saltar

    pxor xmm0, xmm0  ; xmm0 = 0.0 (acumulador de suma)
    mov r12, 0       ; índice = 0

suma_sse_loop:       
    cmp r12, r13     ; sumar todas las notas
    je dividir_sse   ; si ya recorrimos todas, salir

    mov eax, [notas + r12*4]    ; cargar nota[i]
    cvtsi2sd xmm1, eax          ; convertir entero a double
    addsd xmm0, xmm1            ; acumular en xmm0

    inc r12                     ; siguiente elemento
    jmp suma_sse_loop

dividir_sse:     ; calcula la media
    cvtsi2sd xmm1, r13          ; convertir cantidad a double
    divsd xmm0, xmm1            ; xmm0 = xmm0 / xmm1  (media)

    movsd xmm1, [diez_double]   ; xmm1 = 10.0
    mulsd xmm0, xmm1            ; multiplicar media por 10
    cvttsd2si r15, xmm0         ; de double a entero

    mov rax, r15                ; R15 contiene la media multiplicada por 10.
    xor rdx, rdx                ; Limpiar RDX antes de división entera.
    mov rbx, 10                 ; Divisor = 10, para separar parte entera y decimal.
    div rbx                    ; rax = parte entera, rdx = decimal

    ; Guardar parte entera en R12 y parte decimal en R13
    mov r12, rax
    mov r13, rdx

    ; Imprimir texto "Media: "
    mov rax, 1
    mov rdi, 1
    mov rsi, msg_media
    mov rdx, len_msg_media
    syscall

    ; Imprimir parte entera de la Media
    mov rax, r12               ; cargar parte entera
    mov rdi, num_buffer        ; buffer de conversión
    call entero_a_ascii        ; convertir entero a ASCII
    mov r8, rax                ; RAX devuelve longitud de la cadena convertida

    ; write(1, num_buffer, longitud)
    mov rax, 1
    mov rdi, 1
    mov rsi, num_buffer
    mov rdx, r8
    syscall

    ; imprimir el punto decimal
    mov rax, 1
    mov rdi, 1
    mov rsi, punto
    mov rdx, 1
    syscall
 
    ; Imprimir parte decimal de la Media
    add r13b, '0'              ; Convertir el dígito decimal a su ASCII sumando '0'
    mov [num_buffer], r13b     ; Guardar el carácter en num_buffer[0]

    ; Imprimir decimal
    mov rax, 1
    mov rdi, 1
    mov rsi, num_buffer
    mov rdx, 1
    syscall

    ; Imprimir salto de línea después de la media
    mov rax, 1
    mov rdi, 1
    mov rsi, salto
    mov rdx, 1
    syscall

ordenar_notas:
    mov r14, [contador]           ; Cargar la cantidad total de notas
    cmp r14, 1                    ; Si hay 0 o 1 nota, no es necesario ordenar
    jle imprimir_ordenadas_titulo
    dec r14                       ; Preparar cantidad de comparaciones máximas: n - 1

bucle_externo:
    mov r12, 0                  ; Reiniciar índice interno en 0
    mov r15, 0                  ; r15 = 0 significa que aún no hubo swaps en esta pasada

bucle_interno:
    cmp r12, r14                ; Si el índice llegó al final de esta pasada, terminarla
    jge fin_pasada

    mov eax, [notas + r12*4]         ; Cargar dos elementos consecutivos del arreglo
    mov ebx, [notas + r12*4 + 4]
    cmp eax, ebx                     ; Compararlos
    jle no_intercambiar

    mov [notas + r12*4], ebx        ; Si notas[i] > notas[i+1], intercambiar
    mov [notas + r12*4 + 4], eax    ; Guardar el valor mayor en la siguiente posición
    mov r15, 1                      ; Marcar que sí hubo intercambio en esta pasada

no_intercambiar:
    ; Avanzar al siguiente par de elementos
    inc r12
    jmp bucle_interno

fin_pasada:

    ; Si no hubo ningún intercambio en toda la pasada,
    ; el arreglo ya está ordenado y se puede terminar.
    cmp r15, 0
    je imprimir_ordenadas_titulo

    dec r14       ; Reducir el límite superior de comparación
    cmp r14, 0
    jg bucle_externo

imprimir_ordenadas_titulo:     ;imprime las notas ordenadas
    mov rax, 1
    mov rdi, 1
    mov rsi, msg_ordenadas
    mov rdx, len_msg_ordenadas
    syscall

    mov r12, 0               ; Reiniciar índice para imprimir desde el inicio
    mov r13, [contador]      ; Cargar cantidad total de notas

imprimir_ordenadas:
    ; Si ya se imprimieron todas las notas, pasar
    ; al cálculo de la mediana
    cmp r12, r13
    je calcular_mediana

    mov eax, [notas + r12*4]   ; Cargar nota[i]
    mov rdi, num_buffer        ; Convertir entero a texto ASCII
    call entero_a_ascii
    mov r8, rax                ; Guardar longitud del número convertido

    ; Imprimir la nota convertida
    mov rax, 1
    mov rdi, 1
    mov rsi, num_buffer
    mov rdx, r8
    syscall

    ; Imprimir salto de línea
    mov rax, 1
    mov rdi, 1
    mov rsi, salto
    mov rdx, 1
    syscall

    ; Avanzar al siguiente elemento del arreglo ordenado
    inc r12
    jmp imprimir_ordenadas

calcular_mediana:
    mov r13, [contador]     ; Cargar cantidad total de notas
    cmp r13, 0              ; Si no hay notas, saltar al cálculo de moda
    je calcular_moda

    ; Verificar si la cantidad es impar o par.
    ; test r13,1 revisa el bit menos significativo:
    ; 1 = impar, 0 = par
    test r13, 1
    jnz mediana_impar

    ; CASO PAR
    mov rax, r13           ; rax = n / 2
    shr rax, 1
    mov r12, rax           ; r12 = índice del elemento central derecho
    dec rax                ; r14 = índice del elemento central izquierdo = (n/2) - 1
    mov r14, rax
    
    ; Cargar ambos elementos centrales del arreglo ordenado
    mov eax, [notas + r14*4]
    mov ebx, [notas + r12*4]
    
    ; Convertir ambos enteros a double
    cvtsi2sd xmm0, eax
    cvtsi2sd xmm1, ebx

    addsd xmm0, xmm1             ; Sumar los dos valores centrales
    movsd xmm1, [dos_double]     ; Cargar constante 2.0
    divsd xmm0, xmm1             ; Dividir entre 2.0 para obtener la mediana
    jmp imprimir_mediana_sse ; Saltar a la rutina que imprime la mediana calculada en xmm0

     ; CASO IMPAR

mediana_impar:

    ; rax = n / 2
    ; En un arreglo ordenado, ese es el índice central.
    mov rax, r13
    shr rax, 1
    mov eax, [notas + rax*4]   ; Cargar el elemento central del arreglo ordenado
    cvtsi2sd xmm0, eax         ; Convertir la mediana a double y dejarla en xmm0

imprimir_mediana_sse:   ; Formatear mediana con 1 decimal
    movsd xmm1, [diez_double]       ; Multiplicar por 10.0 para conservar un decimal
    mulsd xmm0, xmm1
    cvttsd2si r15, xmm0           ; Convertir el resultado a entero truncado

    mov rax, r15  ; Separar parte entera y decimal
    xor rdx, rdx
    mov rbx, 10
    div rbx       ; rax = parte entera, rdx = decimal
    
    ; Guardar parte entera y parte decimal
    mov r12, rax
    mov r13, rdx

   ; imprimir palabra "mediana"
    mov rax, 1
    mov rdi, 1
    mov rsi, msg_mediana
    mov rdx, len_msg_mediana
    syscall
    
    ; Imprimir parte entera
    mov rax, r12
    mov rdi, num_buffer
    call entero_a_ascii
    mov r8, rax       ; Guardar longitud del entero convertido

    ; Imprimir parte entera
    mov rax, 1
    mov rdi, 1
    mov rsi, num_buffer
    mov rdx, r8
    syscall
    
    ; Imprimir punto decimal
    mov rax, 1
    mov rdi, 1
    mov rsi, punto
    mov rdx, 1
    syscall

    ; Imprimir parte decimal
    add r13b, '0'            ; convertir decimal a ASCII
    mov [num_buffer], r13b
    mov rax, 1
    mov rdi, 1
    mov rsi, num_buffer
    mov rdx, 1
    syscall

    ; Imprimir salto de línea final
    mov rax, 1
    mov rdi, 1
    mov rsi, salto
    mov rdx, 1
    syscall

calcular_moda:
    mov r13, [contador]     ; Cargar cantidad total de notas
    cmp r13, 0              ; Si no hay notas, saltar al cálculo de desviación
    je calcular_desviacion

    mov eax, [notas]     ; Inicializar la moda con el primer elemento del arreglo
    mov r14d, eax        ; r14d = valor de la moda actual
    mov r15, 1           ; r15 = mejor frecuencia encontrada

    mov ebx, eax         ; Inicializar el valor actual y su conteo
    mov r12, 1           ; r12 = frecuencia actual
    mov r11, 1           ; r11 = índice del siguiente elemento a revisar

bucle_moda:
    ; Si ya se recorrió todo el arreglo, terminar
    cmp r11, r13
    jge fin_bucle_moda

    mov eax, [notas + r11*4]   ; Cargar notas[i]
    cmp eax, ebx               ; Comparar con el valor actual
    je mismo_valor

    ; Si cambió el valor, comparar la frecuencia actual
    ; con la mejor frecuencia encontrada hasta ahora

    cmp r12, r15
    jle reiniciar_conteo

    mov r15, r12   ; Si la frecuencia actual es mayor, actualizar la moda
    mov r14d, ebx

reiniciar_conteo:
    mov ebx, eax      ; nuevo valor actual
    mov r12, 1        ; reiniciar frecuencia actual en 1
    inc r11           ; avanzar al siguiente índice
    jmp bucle_moda

mismo_valor:     ; Si el valor se repite, incrementar frecuencia actual
    inc r12
    inc r11
    jmp bucle_moda

fin_bucle_moda:

    ; Al salir del bucle, revisar la última secuencia contada,
    ; porque podría ser la moda y aún no haberse comparado.
    cmp r12, r15
    jle imprimir_moda

    ; Si la última frecuencia es mejor, actualizar la moda
    mov r15, r12
    mov r14d, ebx

imprimir_moda:  ; Imprimir texto "Moda: "
    mov rax, 1
    mov rdi, 1
    mov rsi, msg_moda
    mov rdx, len_msg_moda
    syscall

    ; Convertir la moda a ASCII
    mov eax, r14d
    mov rdi, num_buffer
    call entero_a_ascii
    mov r8, rax     ; Guardar longitud del número convertido

    ; Imprimir la moda
    mov rax, 1
    mov rdi, 1
    mov rsi, num_buffer
    mov rdx, r8
    syscall

    ; Imprimir salto de línea
    mov rax, 1
    mov rdi, 1
    mov rsi, salto
    mov rdx, 1
    syscall

calcular_desviacion:
    ; Inicializar acumuladores SSE para la desviación
    pxor xmm6, xmm6
    pxor xmm0, xmm0
   
    ; Preparar índice y cantidad de elementos
    mov r12, 0
    mov r13, [contador]

recalc_media:      ; Recalcular media
    cmp r12, r13
    je dividir_media_real

    mov eax, [notas + r12*4]  ; cargar nota[i]
    cvtsi2sd xmm1, eax        ; convertir a double
    addsd xmm6, xmm1          ; acumular suma en xmm6
    inc r12
    jmp recalc_media

dividir_media_real:
    cvtsi2sd xmm1, r13      ; media = suma / n
    divsd xmm6, xmm1        ; xmm6 ahora contiene la media real

    pxor xmm2, xmm2         ; inicializar acumulador de varianza
    mov r12, 0

loop_desv:           ; Suma de (xi - media)^2
    cmp r12, r13
    je dividir_varianza

    mov eax, [notas + r12*4]     ; cargar nota[i]
    cvtsi2sd xmm0, eax           ; convertir a double
    subsd xmm0, xmm6             ; xmm0 = xi - media
    mulsd xmm0, xmm0             ; xmm0 = (xi - media)^2
    addsd xmm2, xmm0             ; acumular

    inc r12
    jmp loop_desv

dividir_varianza:

    ; Varianza y desviacion
    cvtsi2sd xmm1, r13      ; varianza = suma / n
    divsd xmm2, xmm1
    sqrtsd xmm2, xmm2       ; desviación estándar = sqrt(varianza)

    movsd xmm1, [diez_double]  ; Formato 1 decimal
    mulsd xmm2, xmm1
    cvttsd2si r15, xmm2        ; convertir a entero

    ; separar entero y decimal
    mov rax, r15
    xor rdx, rdx
    mov rbx, 10
    div rbx

    mov r12, rax    ; parte entera
    mov r13, rdx    ; parte decimal

    ; Imprimir desviacion
    mov rax, 1
    mov rdi, 1
    mov rsi, msg_desv
    mov rdx, len_msg_desv
    syscall

    ; Imprimir parte entera
    mov rax, r12
    mov rdi, num_buffer
    call entero_a_ascii
    mov r8, rax
    mov rax, 1
    mov rdi, 1
    mov rsi, num_buffer
    mov rdx, r8
    syscall

    ; Imprimir punto
    mov rax, 1
    mov rdi, 1
    mov rsi, punto
    mov rdx, 1
    syscall

    ; Imprimir parte decimal
    add r13b, '0'
    mov [num_buffer], r13b
    mov rax, 1
    mov rdi, 1
    mov rsi, num_buffer
    mov rdx, 1
    syscall

    ; Imprimir salto de linea
    mov rax, 1
    mov rdi, 1
    mov rsi, salto
    mov rdx, 1
    syscall

    jmp leer_config

leer_config:    ; Abrir archivo  de config
    mov rax, 2                   ; syscall open
    mov rdi, config_name         ; nombre del archivo
    mov rsi, 0                   ; modo lectura
    syscall
    cmp rax, 0                   ; verificar error
    jl fin_programa

    mov [config_fd], rax         ; guardar file descriptor

    ; Leer archivo de config
    mov rax, 0                   ; syscall read
    mov rdi, [config_fd]
    mov rsi, config_buffer
    mov rdx, 1024                ; máximo 1KB
    syscall
    mov [config_bytes], rax      ; guardar bytes leídos

    ; Cerrar archivo de config
    mov rax, 3
    mov rdi, [config_fd]
    syscall

    ; Valores por defecto
    mov qword [color_cfg], 3
    mov qword [intervalo_cfg], 25
    mov byte [caracter_cfg], '@'

    mov rsi, config_buffer        ; Prepara busqueda en buffer
    mov rcx, [config_bytes]
buscar_color:
    cmp rcx, len_key_color        ; verificar si quedan suficientes bytes
    jl buscar_intervalo_inicio

    ; buscar "COLOR:"
    mov al, [rsi]
    cmp al, 'C'
    jne next_color
    mov al, [rsi+1]
    cmp al, 'O'
    jne next_color
    mov al, [rsi+2]
    cmp al, 'L'
    jne next_color
    mov al, [rsi+3]
    cmp al, 'O'
    jne next_color
    mov al, [rsi+4]
    cmp al, 'R'
    jne next_color
    mov al, [rsi+5]
    cmp al, ':'
    jne next_color

    movzx rax, byte [rsi+6]        ; leer valor después de "COLOR:"
    sub rax, '0'                   ; convertir ASCII a número
    mov [color_cfg], rax
    jmp buscar_intervalo_inicio

next_color:
    ; avanzar en el buffer
    inc rsi
    dec rcx
    jmp buscar_color

buscar_intervalo_inicio:
     ; reiniciar puntero para nueva busqueda
    mov rsi, config_buffer
    mov rcx, [config_bytes]

buscar_intervalo:                ; lógica similar para "INTERVALO:"
    cmp rcx, len_key_intervalo  ; Verificar si aún quedan suficientes bytes para comparar "INTERVALO:"
    jl buscar_caracter_inicio

    ; Comparar carácter por carácter con la clave "INTERVALO:"
    mov al, [rsi]
    cmp al, 'I'
    jne next_intervalo
    mov al, [rsi+1]
    cmp al, 'N'
    jne next_intervalo
    mov al, [rsi+2]
    cmp al, 'T'
    jne next_intervalo
    mov al, [rsi+3]
    cmp al, 'E'
    jne next_intervalo
    mov al, [rsi+4]
    cmp al, 'R'
    jne next_intervalo
    mov al, [rsi+5]
    cmp al, 'V'
    jne next_intervalo
    mov al, [rsi+6]
    cmp al, 'A'
    jne next_intervalo
    mov al, [rsi+7]
    cmp al, 'L'
    jne next_intervalo
    mov al, [rsi+8]
    cmp al, 'O'
    jne next_intervalo
    mov al, [rsi+9]
    cmp al, ':'
    jne next_intervalo

    ; Si encontró "INTERVALO:", tomar el texto a partir de [rsi+10]
    ; y convertirlo a entero con la rutina ascii_a_entero.
    lea rbx, [rsi+10]
    call ascii_a_entero
    mov [intervalo_cfg], rax          ; Guardar el valor numérico del intervalo
    jmp buscar_caracter_inicio        ; Pasar a buscar CARACTER:

next_intervalo:
    ; Avanzar un byte en el buffer y seguir buscando
    inc rsi
    dec rcx
    jmp buscar_intervalo

buscar_caracter_inicio:
    ; Reiniciar puntero y contador para buscar desde el inicio del buffer
    mov rsi, config_buffer
    mov rcx, [config_bytes]

buscar_caracter:
    ; Verificar si quedan suficientes bytes para comparar "CARACTER:"
    cmp rcx, len_key_caracter
    jl imprimir_config

    mov al, [rsi]
    cmp al, 'C'
    jne next_caracter
    mov al, [rsi+1]
    cmp al, 'A'
    jne next_caracter
    mov al, [rsi+2]
    cmp al, 'R'
    jne next_caracter
    mov al, [rsi+3]
    cmp al, 'A'
    jne next_caracter
    mov al, [rsi+4]
    cmp al, 'C'
    jne next_caracter
    mov al, [rsi+5]
    cmp al, 'T'
    jne next_caracter
    mov al, [rsi+6]
    cmp al, 'E'
    jne next_caracter
    mov al, [rsi+7]
    cmp al, 'R'
    jne next_caracter
    mov al, [rsi+8]
    cmp al, ':'
    jne next_caracter

    mov al, [rsi+9]   ; Si encontró "CARACTER:", leer el carácter que viene después del ':'
    mov [caracter_cfg], al
    jmp imprimir_config   ; Pasar a imprimir la configuración obtenida

next_caracter:
    ; Avanzar un byte en el buffer y seguir buscando
    inc rsi
    dec rcx
    jmp buscar_caracter

imprimir_config:           ; Imprimir color
    mov rax, 1
    mov rdi, 1
    mov rsi, msg_color
    mov rdx, len_msg_color
    syscall

    ; Convertir color_cfg a ASCII
    mov rax, [color_cfg]
    mov rdi, num_buffer
    call entero_a_ascii
    mov r8, rax

    ; Imprimir valor del color
    mov rax, 1
    mov rdi, 1
    mov rsi, num_buffer
    mov rdx, r8
    syscall

    ; Salto de línea
    mov rax, 1
    mov rdi, 1
    mov rsi, salto
    mov rdx, 1
    syscall

    ; Imprimir intercvalo
    mov rax, 1
    mov rdi, 1
    mov rsi, msg_intervalo
    mov rdx, len_msg_intervalo
    syscall

    ; Convertir intervalo_cfg a ASCII
    mov rax, [intervalo_cfg]
    mov rdi, num_buffer
    call entero_a_ascii
    mov r8, rax

    ; Imprimir valor del intervalo
    mov rax, 1
    mov rdi, 1
    mov rsi, num_buffer
    mov rdx, r8
    syscall

    ; Salto de línea
    mov rax, 1
    mov rdi, 1
    mov rsi, salto
    mov rdx, 1
    syscall

    ; Imprimir caracter 
    mov rax, 1
    mov rdi, 1
    mov rsi, msg_caracter
    mov rdx, len_msg_caracter
    syscall

    mov al, [caracter_cfg] ; Copiar el carácter al buffer temporal
    mov [num_buffer], al

    ; Imprimir un solo byte
    mov rax, 1
    mov rdi, 1
    mov rsi, num_buffer
    mov rdx, 1
    syscall
   
    ; Salto de línea
    mov rax, 1
    mov rdi, 1
    mov rsi, salto
    mov rdx, 1
    syscall

    jmp calcular_histograma   ; Continuar con la construcción del histograma


; HISTOGRAMA

calcular_histograma:
    ; limpiar bins
    mov rcx, 32            ; rcx = número de bins (32 posiciones)
    mov rdi, bins          ; rdi apunta al inicio del arreglo bins
limpiar_bins:
    cmp rcx, 0              ; ya se limpiaron todos los bins?
    je contar_bins          ; si sí, pasar a contar notas
    mov dword [rdi], 0          ; bins[i] = 0 (inicializar en cero)
    add rdi, 4                  ; avanzar al siguiente bin (4 bytes)
    dec rcx                     ; disminuir contador
    jmp limpiar_bins            ; repetir

contar_bins:
    mov r12, 0            ; r12 = índice de notas (i = 0)
    mov r13, [contador]   ; r13 = cantidad total de notas

loop_contar_bins:
    cmp r12, r13           ; ya se recorrieron todas las notas?
    je imprimir_histograma  ; imprimir histograma

    mov eax, [notas + r12*4]  ; cargar nota actual notas
    xor rdx, rdx               ; limpiar rdx antes de dividir
    mov rbx, [intervalo_cfg]    ; cargar valor del intervalo
    div rbx                    ; rax = indice bin

    cmp rax, 31            ; el indice se sale del arreglo?
    jg siguiente_bin       ; si es mayor, ignorar

    mov ecx, [bins + rax*4]   ; cargar bins[indice]
    inc ecx                   ; bins[indice]++
    mov [bins + rax*4], ecx    ; guardar valor actualizado

siguiente_bin:
    inc r12         ; avanzar al siguiente índice
    jmp loop_contar_bins

imprimir_histograma:

    ;imprimir histograma
    mov rax, 1
    mov rdi, 1
    mov rsi, msg_histograma
    mov rdx, len_msg_histograma
    syscall

    ; numero de bins = (100 / intervalo) + 1
    mov rax, 100                ; cargar 100
    xor rdx, rdx                ; limpiar rdx
    mov rbx, [intervalo_cfg]    ; cargar intervalo
    div rbx                     ; 100 / intervalo
    inc rax                     ; +1
    mov r14, rax              ; total bins

    mov r12, 0                ; r12 = índice del bin actual

loop_imprimir_bin:
    cmp r12, r14         ; ya se imprimieron todos los bins?
    je fin_programa      ; terminar programa

    ; inicio = indice * intervalo
    mov rax, r12                ; rax = índice
    imul rax, [intervalo_cfg]   ; rax = índice * intervalo
    mov r15, rax                ; r15 = inicio del rango

    ; fin = inicio + intervalo - 1
    mov rax, r15                ; rax = inicio
    add rax, [intervalo_cfg]    ; sumar intervalo
    dec rax                     ; restar 1
    mov r13, rax                ; r13 = fin del rango

    ; imprimir inicio
    mov rax, r15
    mov rdi, num_buffer       ; buffer de salida
    call entero_a_ascii       ; convertir a texto
    mov r8, rax               ; guardar longitud
    
    ; imprimir inicio 
    mov rax, 1
    mov rdi, 1
    mov rsi, num_buffer
    mov rdx, r8
    syscall

    ; imprimir guion
    mov rax, 1
    mov rdi, 1
    mov rsi, guion
    mov rdx, 1
    syscall

    ; imprimir fin
    mov rax, r13
    mov rdi, num_buffer
    call entero_a_ascii
    mov r8, rax
    mov rax, 1
    mov rdi, 1
    mov rsi, num_buffer
    mov rdx, r8
    syscall

    ; imprimir ": "
    mov rax, 1
    mov rdi, 1
    mov rsi, dos_puntos_esp
    mov rdx, len_dos_puntos_esp
    syscall

    ; color ANSI
    mov rax, [color_cfg]    ; cargar color configurado
    cmp rax, 1
    je color_rojo
    cmp rax, 2
    je color_verde
    cmp rax, 3
    je color_amarillo
    cmp rax, 4
    je color_azul
    jmp imprimir_barra    ; si no coincide, sin color

color_rojo:
    mov rax, 1
    mov rdi, 1
    mov rsi, ansi_rojo
    mov rdx, len_ansi_rojo
    syscall
    jmp imprimir_barra

color_verde:
    mov rax, 1
    mov rdi, 1
    mov rsi, ansi_verde
    mov rdx, len_ansi_verde
    syscall
    jmp imprimir_barra

color_amarillo:
    mov rax, 1
    mov rdi, 1
    mov rsi, ansi_amarillo
    mov rdx, len_ansi_amarillo
    syscall
    jmp imprimir_barra

color_azul:
    mov rax, 1
    mov rdi, 1
    mov rsi, ansi_azul
    mov rdx, len_ansi_azul
    syscall

imprimir_barra:
    mov r10d, [bins + r12*4]     ; cargar la frecuencia del bin actual en r10d

loop_barra:
    cmp r10d, 0          ; ya se imprimieron todos los caracteres?
    je reset_color       ; salir del loop

    mov al, [caracter_cfg]   ; cargar el carácter configurado
    mov [num_buffer], al     ; guardarlo en el buffer temporal
    mov rax, 1
    mov rdi, 1
    mov rsi, num_buffer   ; dirección del carácter
    mov rdx, 1
    syscall         ; imprimir carácter
 
    dec r10d       ; disminuir contador de caracteres
    jmp loop_barra   ; repetir impresión

reset_color:
    mov rax, 1
    mov rdi, 1
    mov rsi, ansi_reset        ; secuencia ANSI para resetear color
    mov rdx, len_ansi_reset
    syscall           ; aplicar reset de color

    ; imprimir salto de línea
    mov rax, 1
    mov rdi, 1
    mov rsi, salto
    mov rdx, 1
    syscall

    inc r12                  ; pasar al siguiente bin
    jmp loop_imprimir_bin    ; volver al loop principal del histograma


abrir_error:
    ; imprimir error
    mov rax, 1
    mov rdi, 1
    mov rsi, msg_error
    mov rdx, len_error
    syscall

fin_programa:
    ; terminar programa
    mov rax, 60
    mov rdi, 0
    syscall

extraer_nota_final:
    xor rax, rax    ; rax = 0 (acumulador del número)
    mov r8, 1       ; r8 = multiplicador (unidades)

buscar_digitos:
    mov dl, [rbx]     ; leer carácter actual
    cmp dl, '0'       ; menor que '0'?
    jl guardar_nota   ; terminar número
    cmp dl, '9'       ; mayor que '9'?
    jg guardar_nota   ; terminar número

    sub dl, '0'       ; convertir ASCII a número
    movzx rdx, dl     ; extender a 64 bits
    imul rdx, r8      ; multiplicar por potencia de 10
    add rax, rdx      ; acumular en rax

    imul r8, r8, 10    ; siguiente potencia 
    dec rbx             ; moverse hacia atrás en el buffer
    jmp buscar_digitos

guardar_nota:
    mov r9, [contador]   ; r9 = índice actual
    mov [notas + r9*4], eax    ; guardar nota en el arreglo
    inc qword [contador]     ; aumentar contador de notas
    ret                ; regresar

ascii_a_entero:
    xor rax, rax    ; rax = 0 (resultado)

ascii_loop:
    mov dl, [rbx]    ; leer carácter
    cmp dl, '0'      ; fin de cadena?
    jl ascii_fin
    cmp dl, '9'      ; no es dígito?
    jg ascii_fin

    imul rax, rax, 10   ; resultado *= 10
    sub dl, '0'          ; convertir ASCII a número
    movzx rdx, dl
    add rax, rdx      ; sumar dígito

    inc rbx             ; avanzar puntero
    jmp ascii_loop

ascii_fin:
    ret       ; devolver resultado en rax

entero_a_ascii:
    push rbx           ; guardar rbx

    mov rbx, 10           ; divisor base 10
    mov r8, rdi           ; r8 apunta al buffer destino
    add r8, 31            ; moverse al final del buffer
    mov byte [r8], 0      ; colocar terminador nulo

    cmp rax, 0           ; el número es 0?
    jne convertir_loop

    mov byte [rdi], '0'   ; escribir '0'
    mov rax, 1             ; longitud = 1
    pop rbx
    ret

convertir_loop: 
    xor rdx, rdx     ; limpiar rdx antes de dividir
    div rbx          ; dividir entre 10
    add dl, '0'     ; convertir residuo a ASCII
    dec r8          ; mover hacia atrás en buffer
    mov [r8], dl     ; guardar dígito
    cmp rax, 0       ; termino?
    jne convertir_loop

    mov r9, rdi

copiar_loop:
    mov dl, [r8]   ; leer carácter generado
    cmp dl, 0
    je fin_copiar
    mov [r9], dl
    inc r8
    inc r9
    jmp copiar_loop

fin_copiar:
    mov rax, r9       ; copiar al inicio del buffer
    sub rax, rdi       ; longitud = fin - inicio
    pop rbx           ; restaurar rbx
    ret             ; devolver longitud
