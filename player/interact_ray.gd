extends RayCast3D

@export var player: Player

@export var moveable_state: State
@export var talking_state: State
@export var module_state: State

var interacting: Interactable = null

func scan() -> State:
  # TODO: why are there repetitive setting of hover_message.text

  var collider: Object = get_collider() if is_colliding() else null
  if collider is Interactable:
    var res: State = handle_interactable(collider)
    if res:
      return res
  else:
    # looking at nothing, or at something that isn't interactable (wall, floor, ...)
    clear_hover()
  if player.is_equipped():
    player.handle_equipped()
  
  return null

func handle_interactable(collider: Interactable) -> State:
  if interacting != collider:
    switch_hover(collider)

  player.hover_message.text = collider.get_prompt()
  for action: int in collider.interactions.keys():
    if Utils.action_pressed([action]):
      collider.interact(action, owner)
      var focus_state: State = state_for_focus(collider.get_focus())
      if focus_state:
        return focus_state
  return null

func state_for_focus(focus: Interactable.Focus) -> State:
  match focus:
    Interactable.Focus.DIALOGUE:
      return talking_state
    Interactable.Focus.MODULE:
      return module_state
  return null

func clear_hover() -> void:
  if is_instance_valid(interacting):
    interacting.unhighlight()
    interacting.hover_exit(owner)
  interacting = null
  player.hover_message.text = ""

func switch_hover(new_target: Interactable) -> void:
  if is_instance_valid(interacting):
    interacting.unhighlight()
    interacting.hover_exit(owner)
  interacting = new_target
  interacting.hover_enter(owner)
  interacting.highlight()

  if interacting is Item:
    if not interacting.request_equip.is_connected(player.equip):
      interacting.request_equip.connect(player.equip)
    if not interacting.request_pickup.is_connected(player.pickup):
      interacting.request_pickup.connect(player.pickup)