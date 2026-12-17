///|
fn decode_priorities(text : String) -> Array[Enumeration] {
  let json = @wire.strip_nulls(@json.parse(text)) catch { _ => abort("parse") }
  @decode.decode_field(json, "issue_priorities") catch {
    _ => abort("decode")
  }
}

///|
test "an enumeration without custom fields decodes with none" {
  let priorities = decode_priorities(
    (
      #|{"issue_priorities":[{"id":2,"name":"Normal","is_default":true,"active":true}]}
    ),
  )
  assert_eq(priorities, [
    {
      id: 2,
      name: "Normal",
      is_default: true,
      active: true,
      custom_fields: None,
    },
  ])
}

///|
test "an enumeration decodes its single-value, multi-value and empty custom fields" {
  let priorities = decode_priorities(
    (
      #|{"issue_priorities":[{"id":2,"name":"Normal","is_default":true,"active":true,"custom_fields":[{"id":1,"name":"Escalation","value":"on-call"},{"id":2,"name":"Teams","multiple":true,"value":["ops","dev"]},{"id":3,"name":"Note","value":null}]}]}
    ),
  )
  assert_eq(
    priorities[0].custom_fields,
    Some([
      {
        id: 1,
        name: "Escalation",
        value: Some(Single("on-call")),
        multiple: None,
      },
      {
        id: 2,
        name: "Teams",
        value: Some(Multiple(["ops", "dev"])),
        multiple: Some(true),
      },
      { id: 3, name: "Note", value: None, multiple: None, },
    ]),
  )
}
