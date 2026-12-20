/// A door that slides up. height, speed and stay come from its properties in the editor (or its Variable Definitions)
at = 0;
opens = false;
wait = 0;
open = function() { opens = true; wait = stay; };
