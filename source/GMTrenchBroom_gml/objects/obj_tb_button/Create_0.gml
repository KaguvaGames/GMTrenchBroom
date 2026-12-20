/// A button: opens what its arrow in the editor points at. After trenchbroom_spawn, target is that instance
press = function()
{
    if (!instance_exists(target)) { demo_say("This button isn't connected to anything"); exit; }
    with (target) open();
    demo_say("Click!", 1);
};
