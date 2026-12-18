# Sin placeholders: se puede correr tal cual en Git Bash (Windows). Solo lectura. Las salidas traen el serial y el modelo del equipo: no pegarlas en el repo.
# Serial (puede fallar: wmic viene deshabilitado por defecto en Win11 24H2+)
wmic bios get serialnumber

# Modelo, CPU y edición de Windows desde el registro
reg query 'HKLM\HARDWARE\DESCRIPTION\System\BIOS' //v SystemVersion
reg query 'HKLM\HARDWARE\DESCRIPTION\System\CentralProcessor\0' //v ProcessorNameString
reg query 'HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion' //v EditionID

# Alternativa todo en uno
systeminfo | grep -iE "^(OS Name|Nombre del sistema operativo|System Model|Modelo del sistema)"
