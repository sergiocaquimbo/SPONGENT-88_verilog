

# ==========================================
# SPONGENT-88 - LFSR Behavioral Simulation
# Vivado 2023.1
# ==========================================

# Obtener ruta del repositorio
set repo_dir [file normalize \
    [file join [file dirname [info script]] ".."]]

# Buscar proyecto Vivado
set projects [glob -nocomplain \
    [file join $repo_dir "vivado" "*.xpr"]]

if {[llength $projects] != 1} {
    error "No se encontro un unico proyecto Vivado"
}

# Abrir proyecto
open_project [lindex $projects 0]

# Seleccionar testbench
set_property top tb_spongent_lfsr [get_filesets sim_1]

# Configurar tiempo de simulacion
set_property xsim.simulate.runtime 600000ns [get_filesets sim_1]

# Ejecutar simulacion
launch_simulation -mode behavioral

# Cerrar simulador
close_sim

# Cerrar proyecto
close_project

puts "======================================"
puts "Simulacion SPONGENT-88 finalizada"
puts "======================================"
