def find_vial_devices(
    via_stack_json: dict[str, dict[str, object]],
    sideload_vid: int | None = None,
    sideload_pid: int | None = None,
    quiet: bool = False,
) -> list[object]: ...
