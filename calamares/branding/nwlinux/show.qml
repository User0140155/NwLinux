import QtQuick 2.0
import calamares.slideshow 1.0

Presentation {
    id: presentation
    Timer { interval: 6000; running: true; repeat: true; onTriggered: presentation.goToNextSlide() }

    Slide {
        Text { anchors.centerIn: parent; color: "#ffffff"; font.pixelSize: 28
               text: "Устанавливаем NwLinux…\nНа это уйдёт несколько минут." }
    }
    Slide {
        Text { anchors.centerIn: parent; color: "#ffffff"; font.pixelSize: 28
               text: "Сменить стиль можно в любой момент:\nкоманда nw-theme" }
    }
}
