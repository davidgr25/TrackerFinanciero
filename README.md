# Finanzas App

Aplicación Flutter de finanzas personales con SQLite local y API REST local
con PostgreSQL para cuentas que requieren sincronización.

## Modelo de datos

La versión 3 de la base de datos organiza la información en estas tablas:

- `categories`: catálogo único por nombre y tipo (`gasto` o `ingreso`).
- `transactions`: referencia una categoría del mismo tipo mediante una clave
  foránea compuesta; conserva los datos y metadatos de cada movimiento.
- `budgets`: referencia una categoría de gasto y es única por categoría y
  periodo mensual (`YYYY-MM`).
- `saving_goals`: distingue metas de `ahorro` y `deuda`. Para deudas,
  `current_amount` es el saldo pendiente, `target_amount` el saldo original,
  `monthly_amount` el pago mensual previsto y `annual_interest_rate` la tasa
  anual.

Al actualizar una base existente desde la versión 2, la migración conserva
transacciones, presupuestos y metas. Los presupuestos antiguos, que no tenían
periodo, se asignan al mes local en el que ocurre la migración. Las metas
existentes se conservan como metas de ahorro.

## Lógica de negocio reactiva

`FinanceProvider` calcula balances y totales, permite agrupar movimientos por
categoría o por día, semana (lunes a domingo) y mes, y ofrece resúmenes para
rango de fechas. Las operaciones de alta, actualización y eliminación recargan
el estado y notifican a los consumidores de Provider.

La lógica depende de `FinanceRepository`, de modo que sus cálculos y
actualizaciones reactivas pueden probarse sin abrir la base SQLite.

## Captura de transacciones

El modal de movimientos inicia los montos y la nota vacíos. Los campos
monetarios filtran caracteres no numéricos, agrupan miles, permiten hasta dos
decimales y se validan antes de guardar. Para ingresos no netos se requiere un
monto bruto igual o superior al monto recibido. La nota es opcional; si se deja
vacía, el nombre de la categoría se usa como título del movimiento.

## Analítica y visualizaciones

La pantalla de estadísticas calcula la distribución de egresos usando todas las
categorías que tengan gastos en el periodo elegido. La dona no inventa valores
para categorías vacías; la leyenda presenta el monto y el porcentaje del total.
El gráfico temporal compara los últimos siete días, semanas calendario de lunes
a domingo dentro del mes, o los meses del año en curso.

## Alertas presupuestarias

El estado de cada presupuesto se calcula con el gasto de su categoría en el
mes correspondiente: verde por debajo del 75%, amarillo desde el 75% hasta el
90% inclusive y rojo por encima del 90%, incluso si aún no rebasa el límite.
Las alertas muestran todas las categorías que requieren atención. Un límite
cero se marca excedido cuando existe gasto y se etiqueta como “Sin límite”.

Desde la pantalla de presupuestos se pueden crear, editar y eliminar límites
mensuales. Solo se permite un presupuesto por categoría y mes; el gasto y las
alertas se actualizan automáticamente al guardar o borrar.

## Persistencia al ejecutar en web

En web, SQLite se guarda en IndexedDB, que está asociado al origen completo
(incluidos el navegador y el puerto). Para mantener los mismos datos al
desarrollar, en VS Code ejecuta la configuración **Finanzas App (web
persistente)** desde Run and Debug; esta usa siempre el puerto `8081`. También
puedes ejecutar `flutter run -d chrome --web-port 8081`. Evita cambiar de
puerto, navegador o perfil y no borres los datos del sitio. Elimina esos datos
solo si quieres reiniciar la base manualmente.

Los datos que se guardaron antes desde otro puerto o un perfil temporal no se
migran automáticamente al origen fijo; el navegador los mantiene separados
por origen.

## API local y cuentas

La carpeta `backend/Finanzas.Api` contiene una API REST para autenticación,
transacciones, presupuestos y metas. Usa ASP.NET Core 10, JWT y PostgreSQL.
Los registros financieros quedan asociados al usuario autenticado; el servidor
no acepta un `userId` enviado por Flutter para elegir a quién pertenecen.

1. Instala el SDK .NET 10 y PostgreSQL. Crea una base `finanzas_app` y un rol
   con permiso para conectarse y crear tablas en esa base.
2. Desde PowerShell, ejecuta `.\setup-local.ps1` dentro de
   `backend\Finanzas.Api`. El script solicita la contraseña de PostgreSQL sin
   mostrarla, genera una clave JWT aleatoria y guarda ambas en .NET User
   Secrets, fuera del repositorio.
3. En `backend\Finanzas.Api`, ejecuta `dotnet run --launch-profile http`.
   Comprueba `http://localhost:5216/api/health` y abre
   `http://localhost:5216/openapi/v1.json`.
4. Ejecuta Flutter en Chrome con Run and Debug (**Finanzas App (web
   persistente)**). La configuración utiliza `localhost:8081` y Flutter se
   conecta a la API en `localhost:5216`.
5. Registra una cuenta desde la pantalla de acceso. El token JWT se guarda con
   `flutter_secure_storage`; iniciar sesión cambia los datos financieros a la
   API. La opción **Continuar solo en este dispositivo** conserva el uso del
   repositorio SQLite.

El esquema PostgreSQL se crea al iniciar la API localmente si aún no existe.
`backend\Finanzas.Api\Finanzas.Api.http` contiene solicitudes de ejemplo para
probar los endpoints. La API y la base de datos son locales; no sincronizan
entre dispositivos mientras no se desplieguen a un servidor.

Los datos que ya estaban en SQLite no se borran, pero tampoco se copian
automáticamente a PostgreSQL. Las cuentas son independientes, no hay modo
offline con cola de cambios, recuperación de contraseña ni renovación de
tokens en esta primera versión. Antes de publicar el servicio se deben agregar
migraciones EF Core, HTTPS, limitación de intentos de acceso, recuperación de
cuenta y políticas de CORS/secretos de producción.
