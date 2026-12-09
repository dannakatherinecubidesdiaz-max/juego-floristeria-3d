# Floristería 3D: ramos, perfumes y pociones

Simulación acogedora en 3D ambientada en una floristería y perfumería. La tienda combina paredes terracota, madera y un techo abovedado tipo invernadero con cristal, luces cálidas y enredaderas. La cámara muestra el interior y la dueña puede salir por la puerta principal a una zona exterior limitada y volver a entrar.

## Características

- Atiende clientes de apariencias variadas que entran y esperan sentados.
- Progresa por **3 niveles**, atendiendo **5 clientes por nivel**.
- Prepara y entrega pedidos de **ramos** y **perfumes** desde el nivel 1; desde el nivel 2 también aparecen pedidos de **pociones**.
- Recoge ingredientes de los estantes y llévalos a la estación de elaboración. Según el pedido, funciona como mesa de ramos o perfumes, o como **Caldero de pociones**.
- Revisa los ingredientes y etiquetas del pedido, recoge el producto terminado y entrégalo al cliente para obtener monedas y puntos.
- Camina por la tienda y recorre el tramo exterior habilitado frente a la fachada.

## Controles

| Acción | Control |
| --- | --- |
| Mover a la dueña | `W`, `A`, `S`, `D` o flechas |
| Interactuar con estantes, estación, papelera o cliente | `E` o clic izquierdo |

Para preparar un pedido, recoge ingredientes de los estantes, deposítalos en la estación y completa la receta indicada. Después, recoge el producto y entrégalo al cliente sentado.

## Estructura del proyecto

Los archivos del juego se encuentran en `game_floristeria_pociones/`:

```text
game_floristeria_pociones/
├── scenes/
│   ├── main_shop.tscn          # Tienda y escena jugable
│   ├── player.tscn             # Jugadora y cámara
│   ├── counter_customer.tscn   # Cliente y mostrador
│   ├── workbench.tscn          # Estación de elaboración
│   ├── shelf_station.tscn      # Estante interactivo
│   ├── trash_bin.tscn          # Papelera
│   └── hud.tscn                # Interfaz
├── scripts/
│   ├── game_manager.gd         # Niveles, pedidos, progreso y recompensas
│   ├── player_controller.gd    # Movimiento, cámara e interacción
│   ├── counter_customer.gd     # Llegada, postura y entrega al cliente
│   ├── workbench.gd            # Recetas y productos terminados
│   ├── shelf_station.gd        # Recogida y desbloqueo de ingredientes
│   ├── trash_bin.gd            # Limpieza de la mano o estación
│   ├── hud_controller.gd       # Pedidos, estado e información en pantalla
│   └── ingredient_data.gd      # Datos de cada ingrediente
└── resources/
    └── ingredients/            # Recursos .tres de ingredientes
```

Los ingredientes incluidos son eucalipto, frasco de cristal, girasol, jazmín, lavanda, lazo dorado, menta, miel, rosa y vainilla.

## Abrir y ejecutar

1. Instala y abre **Godot Engine 4.7.2**.
2. Desde el Project Manager, importa la carpeta raíz del repositorio, que contiene `project.godot`, y abre el proyecto.
3. En el panel **FileSystem**, abre `game_floristeria_pociones/scenes/main_shop.tscn`.
4. Ejecuta la escena actual con **F6** o con **Run Current Scene**.

La configuración actual del proyecto declara compatibilidad con Godot 4.7 y no define una escena principal en `project.godot`; por eso se indica ejecutar `main_shop.tscn` como escena actual.
