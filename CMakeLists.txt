cmake_minimum_required(VERSION 3.20)
project(ArchApps VERSION 0.1.0 LANGUAGES CXX)
include(GNUInstallDirs)
set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
find_package(Qt6 6.8 REQUIRED COMPONENTS Gui Qml Quick QuickControls2)
qt_standard_project_setup(REQUIRES 6.8)

qt_add_executable(arch-apps-gui src/app/main.cpp src/app/backend.cpp)
qt_add_qml_module(arch-apps-gui URI ArchApps VERSION 1.0 QML_FILES src/ui/Main.qml src/ui/ItemCard.qml src/ui/Chip.qml)
target_link_libraries(arch-apps-gui PRIVATE Qt6::Gui Qt6::Qml Qt6::Quick Qt6::QuickControls2)

install(TARGETS arch-apps-gui RUNTIME DESTINATION ${CMAKE_INSTALL_BINDIR})
install(PROGRAMS bin/arch-apps DESTINATION ${CMAKE_INSTALL_BINDIR})
install(DIRECTORY catalog/ DESTINATION ${CMAKE_INSTALL_DATADIR}/arch-apps/catalog USE_SOURCE_PERMISSIONS)
install(DIRECTORY x86/ DESTINATION ${CMAKE_INSTALL_DATADIR}/arch-apps/x86 USE_SOURCE_PERMISSIONS)
install(FILES data/io.github.jc372.arch-apps.desktop DESTINATION ${CMAKE_INSTALL_DATADIR}/applications)
install(FILES data/io.github.jc372.arch-apps.policy DESTINATION ${CMAKE_INSTALL_DATADIR}/polkit-1/actions)
# The public key catalog updates must be signed with (README, "Catalog updates").
install(FILES data/catalog-signers DESTINATION ${CMAKE_INSTALL_DATADIR}/arch-apps)
# Opens the app once at the first login (arch-apps-gui --welcome does nothing after that).
install(FILES data/io.github.jc372.arch-apps-welcome.desktop DESTINATION /etc/xdg/autostart)
install(FILES LICENSE DESTINATION ${CMAKE_INSTALL_DATADIR}/licenses/arch-apps)
