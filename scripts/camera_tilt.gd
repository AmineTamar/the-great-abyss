class_name CameraTilt
## Fixed 35° elevated orthographic view. Ground depth and heights are foreshortened on screen;
## gameplay stays in plain screen space (straight screen-relative movement).

const PITCH_DEG := 35.0
const GROUND := 0.573576  ## sin(35°): screen px per unit of ground depth.
const HEIGHT := 0.819152  ## cos(35°): screen px per unit of vertical height.
