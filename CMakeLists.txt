cmake_minimum_required(VERSION 3.20)
project(ArchApps VERSION 0.2.0 LANGUAGES CXX)
include(GNUInstallDirs)
set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
# The window needs Qt 6.8. Without it (-DJIGS_GUI=OFF), the jigs command still installs and works.
option(JIGS_GUI "Build the Qt window" ON)
option(JIGS_WELCOME "Open the app once at each account's first login" ON)

if(JIGS_GUI)
    find_package(Qt6 6.8 REQUIRED COMPONENTS Gui Qml Quick QuickControls2)
    qt_standard_project_setup(REQUIRES 6.8)

    qt_add_executable(jigs-gui src/app/main.cpp src/app/backend.cpp)
    qt_add_qml_module(jigs-gui URI ArchApps VERSION 1.0 QML_FILES src/ui/Main.qml src/ui/ItemCard.qml src/ui/Chip.qml)
    qt_add_resources(jigs-gui icon PREFIX / BASE data FILES data/com.thinhammer.jigs.svg)
    target_link_libraries(jigs-gui PRIVATE Qt6::Gui Qt6::Qml Qt6::Quick Qt6::QuickControls2)

    install(TARGETS jigs-gui RUNTIME DESTINATION ${CMAKE_INSTALL_BINDIR})
    install(FILES data/com.thinhammer.jigs.desktop DESTINATION ${CMAKE_INSTALL_DATADIR}/applications)
    install(FILES data/com.thinhammer.jigs.svg DESTINATION ${CMAKE_INSTALL_DATADIR}/icons/hicolor/scalable/apps)
    # Opens the app once at the first login (jigs-gui --welcome does nothing after that).
    if(JIGS_WELCOME)
        install(FILES data/com.thinhammer.jigs-welcome.desktop DESTINATION /etc/xdg/autostart)
    endif()
endif()

install(PROGRAMS bin/jigs bin/arch-apps DESTINATION ${CMAKE_INSTALL_BINDIR})
install(DIRECTORY catalog/ DESTINATION ${CMAKE_INSTALL_DATADIR}/jigs/catalog USE_SOURCE_PERMISSIONS)
install(DIRECTORY x86/ DESTINATION ${CMAKE_INSTALL_DATADIR}/jigs/x86 USE_SOURCE_PERMISSIONS)
install(FILES data/com.thinhammer.jigs.desktop DESTINATION ${CMAKE_INSTALL_DATADIR}/applications)
configure_file(data/com.thinhammer.jigs.policy com.thinhammer.jigs.policy @ONLY)
install(FILES ${CMAKE_CURRENT_BINARY_DIR}/com.thinhammer.jigs.policy DESTINATION ${CMAKE_INSTALL_DATADIR}/polkit-1/actions)
# The public key catalog updates must be signed with (README, "Catalog updates").
install(FILES data/catalog-signers DESTINATION ${CMAKE_INSTALL_DATADIR}/jigs)
install(FILES data/release-signers DESTINATION ${CMAKE_INSTALL_DATADIR}/jigs)
install(FILES LICENSE DESTINATION ${CMAKE_INSTALL_DATADIR}/licenses/jigs)
