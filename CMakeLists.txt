cmake_minimum_required(VERSION 3.21)
project(FancyAi VERSION 0.2.0 LANGUAGES CXX)

include(GNUInstallDirs)
include(CTest)

find_package(Qt6 6.7 REQUIRED COMPONENTS Quick QuickControls2 Network)
find_package(SQLite3 REQUIRED)
qt_standard_project_setup(REQUIRES 6.7)

qt_add_executable(mockroom
    src/main.cpp
    src/Diagnostics.cpp
    src/Diagnostics.h
    src/Backend.cpp
    src/Backend.h
    src/ThemeSettings.cpp
    src/ThemeSettings.h
)
set_target_properties(mockroom PROPERTIES OUTPUT_NAME fancy.ai)
# Shared Qt discovers QML plugins at runtime.
if(QT6_IS_SHARED_LIBS_BUILD)
    set(fancy_qml_scan_option NO_IMPORT_SCAN)
endif()
set(fancy_qml_files
    qml/Main.qml
    qml/MainShell.qml
    qml/Theme.qml
    qml/screens/Analytics.qml
    qml/screens/ComponentGallery.qml
    qml/screens/Dashboard.qml
    qml/screens/QuestionBank.qml
    qml/screens/Sets.qml
    qml/screens/SimulatorStart.qml
    qml/screens/SimulatorSession.qml
    qml/screens/SimulatorResults.qml
    qml/expressive/ExpressiveBackdrop.qml
    qml/expressive/ExpressiveButton.qml
    qml/expressive/ExpressiveIcon.qml
    qml/expressive/ExpressiveSurface.qml
    qml/expressive/ExpressiveText.qml
    qml/expressive/Motion.qml
    qml/expressive/Mui.qml
    qml/expressive/AppShape.qml
    qml/expressive/IconContext.qml
    qml/expressive/AlignmentDebug.qml
    qml/expressive/AlignmentGuide.qml
    qml/expressive/MotionSpring.qml
    qml/expressive/OverlayPlacement.qml
    qml/expressive/OverlayMotion.qml
    qml/expressive/MotionCue.qml
    qml/expressive/MotionMetric.qml
    qml/expressive/MotionReflow.qml
    qml/expressive/ExpressiveEmpty.qml
    qml/expressive/ExpressiveRing.qml
    qml/expressive/ExpressiveActions.qml
    qml/expressive/ExpressiveHeading.qml
    qml/expressive/ExpressiveStat.qml
    qml/expressive/ExpressivePicker.qml
    qml/expressive/ExpressiveCheck.qml
    qml/expressive/ExpressiveChoiceIndicator.qml
    qml/expressive/ExpressiveRadio.qml
    qml/expressive/ExpressiveChip.qml
    qml/expressive/ExpressiveSkeleton.qml
    qml/expressive/ExpressiveDialog.qml
    qml/expressive/ExpressiveEditor.qml
    qml/expressive/ExpressiveField.qml
    qml/expressive/ExpressivePopover.qml
    qml/expressive/ExpressiveProgress.qml
    qml/expressive/ExpressiveSlider.qml
    qml/expressive/ExpressiveSegments.qml
    qml/expressive/ExpressiveSwitch.qml
    qml/components/Appearance.qml
    qml/components/ClockTools.qml
    qml/components/Icon.qml
    qml/components/FloatingPixelNav.qml
    qml/components/PixelHeader.qml
    qml/components/PixelPill.qml
    qml/components/PixelScene.qml
    qml/components/ScoreTrend.qml
    qml/components/SetsChart.qml
    qml/components/Surface.qml
    qml/components/SurfaceMenu.qml
    qml/components/SurfaceMenuItem.qml
    qml/components/SurfaceSelect.qml
    qml/components/SurfaceTooltip.qml
    qml/logic/Exam.js
    qml/logic/IconPaths.js
    qml/logic/Import.js
    qml/logic/Practice.js
    qml/logic/SetAllocation.mjs
    qml/logic/SetSelection.mjs
    qml/logic/Classification.mjs
    qml/logic/SpacedReview.js
    qml/logic/SectionTiming.js
    qml/logic/BulkEdit.js
    qml/logic/AnswerHistory.js
)

# Keep the existing module URLs and relative JavaScript imports.
foreach(source IN LISTS fancy_qml_files)
    get_filename_component(module_file "${source}" NAME)
    set_source_files_properties("${source}" PROPERTIES QT_RESOURCE_ALIAS "${module_file}")
endforeach()
set_source_files_properties(qml/Theme.qml qml/expressive/Motion.qml qml/expressive/Mui.qml qml/expressive/AppShape.qml qml/expressive/AlignmentDebug.qml qml/expressive/IconContext.qml PROPERTIES QT_QML_SINGLETON_TYPE TRUE)

set(fancy_font_files
    assets/fonts/PixelifySans.ttf
    assets/fonts/PixelifySans-OFL.txt
    assets/fonts/CascadiaMono.ttf
    assets/fonts/CascadiaMono-OFL.txt
)
foreach(source IN LISTS fancy_font_files)
    get_filename_component(font_file "${source}" NAME)
    set_source_files_properties("${source}" PROPERTIES QT_RESOURCE_ALIAS "fonts/${font_file}")
endforeach()

set_source_files_properties(qml/logic/SetAllocationWorker.mjs PROPERTIES QT_RESOURCE_ALIAS "SetAllocationWorker.mjs")

qt_add_qml_module(mockroom
    ${fancy_qml_scan_option}
    URI FancyAi
    QML_FILES ${fancy_qml_files}
    RESOURCES ${fancy_font_files} qml/logic/SetAllocationWorker.mjs
)
target_link_libraries(mockroom PRIVATE Qt6::Quick Qt6::QuickControls2 Qt6::Network SQLite::SQLite3)

install(TARGETS mockroom RUNTIME DESTINATION ${CMAKE_INSTALL_BINDIR})
install(FILES packaging/fancy.ai.desktop DESTINATION ${CMAKE_INSTALL_DATADIR}/applications)
install(FILES assets/icons/fancy.ai-logo.png DESTINATION ${CMAKE_INSTALL_DATADIR}/icons/hicolor/512x512/apps RENAME fancy.ai.png)
install(FILES LICENSE assets/fonts/CascadiaMono-OFL.txt assets/fonts/PixelifySans-OFL.txt DESTINATION ${CMAKE_INSTALL_DATADIR}/licenses/fancy-ai)

if(BUILD_TESTING)
    add_test(NAME startup COMMAND bash "${CMAKE_CURRENT_SOURCE_DIR}/scripts/smoke-test.sh" "$<TARGET_FILE:mockroom>")
    add_test(NAME component_gallery COMMAND bash "${CMAKE_CURRENT_SOURCE_DIR}/scripts/smoke-test.sh" "$<TARGET_FILE:mockroom>" --component-gallery)
    add_executable(study-logic-test tests/study-logic.cpp)
    target_link_libraries(study-logic-test PRIVATE Qt6::Qml)
    add_test(NAME study_logic COMMAND study-logic-test "${CMAKE_CURRENT_SOURCE_DIR}/qml/logic")
    foreach(group IN ITEMS spaced_review exam_rules bulk_edit set_allocation)
        add_test(NAME ${group} COMMAND study-logic-test "${CMAKE_CURRENT_SOURCE_DIR}/qml/logic" ${group})
    endforeach()
    add_executable(review-storage-test tests/review-storage.cpp src/Backend.cpp src/Backend.h)
    target_link_libraries(review-storage-test PRIVATE Qt6::Gui Qt6::Network Qt6::Qml SQLite::SQLite3)
    qt_add_resources(review-storage-test import_test_assets PREFIX "/qt/qml/FancyAi"
        BASE "qml/logic" FILES "qml/logic/Import.js")
    add_test(NAME review_storage COMMAND review-storage-test)
    set_tests_properties(startup component_gallery study_logic review_storage spaced_review exam_rules bulk_edit set_allocation PROPERTIES TIMEOUT 20)
endif()
