///|
test "a create body carries the name and leaves unset fields out" {
  assert_eq(
    Create::new(name="v1").to_body().stringify(),
    "{\"version\":{\"name\":\"v1\"}}",
  )
}

///|
test "an update body leaves unset fields out" {
  assert_eq(
    Update::new(
      description=Set("d"),
      status=Locked,
      due_date=Set("2026-12-31"),
      sharing=Tree,
      wiki_page_title=Set("Home"),
    )
    .to_body()
    .stringify(),
    "{\"version\":{\"description\":\"d\",\"status\":\"locked\",\"due_date\":\"2026-12-31\",\"sharing\":\"tree\",\"wiki_page_title\":\"Home\"}}",
  )
}

///|
test "a version decodes from a Redmine response" {
  let json = @json.parse(
    (
      #|{"version":{"id":1,"project":{"id":1,"name":"Demo"},"name":"v1","description":"","status":"open","due_date":null,"sharing":"none","wiki_page_title":null,"estimated_hours":0.0,"spent_hours":0.0,"created_on":"2026-10-15T18:06:44Z","updated_on":"2026-10-15T18:06:44Z"}}
    ),
  )
  let version : Version = @decode.decode_field(
    @wire.strip_nulls(json),
    "version",
  ) catch {
    _ => fail("decode")
  }
  assert_eq(version.status, Open)
  assert_eq(version.sharing, None)
  assert_eq(version.due_date, None)
  assert_eq(version.description, Some(""))
  assert_eq(version.custom_fields, None)
}

///|
test "an unknown version status fails to decode naming the wire value" {
  try @json.from_json(Json("done")) catch {
    @json.JsonDecodeError((_, reason)) =>
      assert_eq(reason, "Status::from_json: unknown version status `done`")
  } noraise {
    (_ : Status) => fail("expected a decode error")
  }
}

///|
test "an unknown version sharing fails to decode naming the wire value" {
  try @json.from_json(Json("galaxy")) catch {
    @json.JsonDecodeError((_, reason)) =>
      assert_eq(reason, "Sharing::from_json: unknown version sharing `galaxy`")
  } noraise {
    (_ : Sharing) => fail("expected a decode error")
  }
}

///|
test "an update body sends null for a cleared field" {
  assert_eq(
    Update::new(due_date=Clear, wiki_page_title=Clear, description=Clear)
    .to_body()
    .stringify(),
    "{\"version\":{\"description\":null,\"due_date\":null,\"wiki_page_title\":null}}",
  )
}

///|
test "every version status is listed and round-trips through its wire name" {
  assert_eq(Status::all(), [Open, Locked, Closed])
  for status in Status::all() {
    assert_eq(Status::from_wire(status.to_wire()), Some(status))
  }
}

///|
test "every version sharing is listed and round-trips through its wire name" {
  assert_eq(Sharing::all(), [None, Descendants, Hierarchy, Tree, System])
  for sharing in Sharing::all() {
    assert_eq(Sharing::from_wire(sharing.to_wire()), Some(sharing))
  }
}

///|
test "a create body carries every optional field under Redmine's key" {
  assert_eq(
    Create::new(
      name="v1",
      description="d",
      status=Locked,
      due_date="2026-12-31",
      sharing=Tree,
      wiki_page_title="Home",
    )
    .to_body()
    .stringify(),
    "{\"version\":{\"name\":\"v1\",\"description\":\"d\",\"status\":\"locked\",\"due_date\":\"2026-12-31\",\"sharing\":\"tree\",\"wiki_page_title\":\"Home\"}}",
  )
}

///|
test "an update body carries the name under Redmine's key" {
  assert_eq(
    Update::new(name="v2").to_body().stringify(),
    "{\"version\":{\"name\":\"v2\"}}",
  )
}

///|
test "every version status is sent under Redmine's word" {
  assert_eq(Status::all().map(Status::to_wire), ["open", "locked", "closed"])
}

///|
test "every version sharing is sent under Redmine's word" {
  assert_eq(Sharing::all().map(Sharing::to_wire), [
    "none", "descendants", "hierarchy", "tree", "system",
  ])
}

///|
test "a version decodes its single-value, multi-value and empty custom fields" {
  let json = @json.parse(
    (
      #|{"version":{"id":1,"project":{"id":1,"name":"Demo"},"name":"v1","description":"","status":"open","due_date":null,"sharing":"none","wiki_page_title":null,"created_on":"2026-10-15T18:06:44Z","updated_on":"2026-10-15T18:06:44Z","custom_fields":[{"id":1,"name":"Codename","value":"Apollo"},{"id":2,"name":"Platforms","multiple":true,"value":["linux","macos"]},{"id":3,"name":"Note","value":null}]}}
    ),
  )
  let version : Version = @decode.decode_field(
    @wire.strip_nulls(json),
    "version",
  ) catch {
    _ => fail("decode")
  }
  assert_eq(
    version.custom_fields,
    Some([
      {
        id: 1,
        name: "Codename",
        value: Some(Single("Apollo")),
        multiple: None,
      },
      {
        id: 2,
        name: "Platforms",
        value: Some(Multiple(["linux", "macos"])),
        multiple: Some(true),
      },
      { id: 3, name: "Note", value: None, multiple: None, },
    ]),
  )
}

///|
test "a create body carries custom fields as id and value pairs" {
  assert_eq(
    Create::new(name="v1", custom_fields=[
      { id: 1, value: Single("Apollo"), },
      { id: 2, value: Multiple(["linux", "macos"]), },
    ])
    .to_body()
    .stringify(),
    "{\"version\":{\"name\":\"v1\",\"custom_fields\":[{\"id\":1,\"value\":\"Apollo\"},{\"id\":2,\"value\":[\"linux\",\"macos\"]}]}}",
  )
}

///|
test "an update body carries custom fields, an empty value included" {
  assert_eq(
    Update::new(custom_fields=[
      { id: 1, value: Single(""), },
      { id: 2, value: Multiple([]), },
    ])
    .to_body()
    .stringify(),
    "{\"version\":{\"custom_fields\":[{\"id\":1,\"value\":\"\"},{\"id\":2,\"value\":[]}]}}",
  )
}
