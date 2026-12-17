///|
test "time entry list query names only the filters that are set" {
  let query : ListQuery = {
    project_id: Some(1),
    user_id: None,
    spent_on: None,
    from: Some("2026-10-01"),
    to: Some("2026-10-31"),
  }
  inspect(
    @wire.encode_query(query.to_query()),
    content="project_id=1&from=2026-10-01&to=2026-10-31",
  )
}

///|
test "time entry list query with no filters sends no parameters" {
  let query : ListQuery = {
    project_id: None,
    user_id: None,
    spent_on: None,
    from: None,
    to: None,
  }
  inspect(@wire.encode_query(query.to_query()), content="")
}

///|
test "create body omits unset fields and wraps them in time_entry" {
  let create : Create = {
    hours: 1.5,
    issue_id: None,
    project_id: Some(1),
    spent_on: Some("2026-10-10"),
    activity_id: Some(8),
    comments: None,
    custom_fields: None,
  }
  inspect(
    create.to_body().stringify(),
    content=(
      #|{"time_entry":{"hours":1.5,"project_id":1,"spent_on":"2026-10-10","activity_id":8}}
    ),
  )
}

///|
test "update body with only hours sends just that field" {
  let update : Update = {
    hours: Some(2.0),
    issue_id: None,
    project_id: None,
    spent_on: None,
    activity_id: None,
    comments: None,
    custom_fields: None,
  }
  inspect(
    update.to_body().stringify(),
    content=(
      #|{"time_entry":{"hours":2}}
    ),
  )
}

///|
test "a time entry response decodes with an issue and null comments" {
  let text =
    #|{"time_entry":{"id":7,"project":{"id":1,"name":"Demo"},"issue":{"id":3},"user":{"id":1,"name":"Redmine Admin"},"activity":{"id":8,"name":"Design"},"hours":1.5,"comments":null,"spent_on":"2026-10-10","created_on":"2026-10-15T18:06:58Z","updated_on":"2026-10-15T18:06:58Z"}}
  let json = @wire.strip_nulls(@json.parse(text))
  let entry : Entry = @decode.decode_field(json, "time_entry") catch {
    _ => abort("decode failed")
  }
  assert_eq(entry.id, 7)
  assert_eq(entry.issue, Some({ id: 3, }))
  assert_eq(entry.comments, None)
  assert_eq(entry.hours, 1.5)
  assert_eq(entry.custom_fields, None)
}

///|
test "a time entry's custom field values decode as one string or several" {
  let text =
    #|{"time_entry":{"id":7,"project":{"id":1,"name":"Demo"},"user":{"id":1,"name":"Redmine Admin"},"activity":{"id":8,"name":"Design"},"hours":1.5,"spent_on":"2026-10-10","created_on":"2026-10-15T18:06:58Z","updated_on":"2026-10-15T18:06:58Z","custom_fields":[{"id":1,"name":"Billable","value":"1"},{"id":2,"name":"Tags","multiple":true,"value":["a","b"]},{"id":3,"name":"Note","value":null}]}}
  let json = @wire.strip_nulls(@json.parse(text))
  let entry : Entry = @decode.decode_field(json, "time_entry") catch {
    _ => abort("decode failed")
  }
  assert_eq(
    entry.custom_fields,
    Some([
      { id: 1, name: "Billable", value: Some(Single("1")), multiple: None, },
      {
        id: 2,
        name: "Tags",
        value: Some(Multiple(["a", "b"])),
        multiple: Some(true),
      },
      { id: 3, name: "Note", value: None, multiple: None, },
    ]),
  )
}

///|
test "an update body sends null for a cleared issue or comments" {
  inspect(
    Update::new(issue_id=Clear, comments=Clear).to_body().stringify(),
    content=(
      #|{"time_entry":{"issue_id":null,"comments":null}}
    ),
  )
}

///|
test "time entry list query sends every filter under Redmine's name" {
  let query : ListQuery = {
    project_id: Some(1),
    user_id: Some(2),
    spent_on: Some("2026-10-10"),
    from: Some("2026-10-01"),
    to: Some("2026-10-31"),
  }
  assert_eq(query.to_query(), [
    ("project_id", "1"),
    ("user_id", "2"),
    ("spent_on", "2026-10-10"),
    ("from", "2026-10-01"),
    ("to", "2026-10-31"),
  ])
}

///|
test "create body carries every field under Redmine's key" {
  let create : Create = {
    hours: 1.5,
    issue_id: Some(3),
    project_id: Some(1),
    spent_on: Some("2026-10-10"),
    activity_id: Some(8),
    comments: Some("c"),
    custom_fields: None,
  }
  assert_eq(
    create.to_body().stringify(),
    "{\"time_entry\":{\"hours\":1.5,\"issue_id\":3,\"project_id\":1,\"spent_on\":\"2026-10-10\",\"activity_id\":8,\"comments\":\"c\"}}",
  )
}

///|
test "update body carries every field under Redmine's key" {
  let update : Update = {
    hours: Some(2.0),
    issue_id: Some(Set(3)),
    project_id: Some(1),
    spent_on: Some("2026-10-10"),
    activity_id: Some(8),
    comments: Some(Set("c")),
    custom_fields: None,
  }
  assert_eq(
    update.to_body().stringify(),
    "{\"time_entry\":{\"hours\":2,\"issue_id\":3,\"project_id\":1,\"spent_on\":\"2026-10-10\",\"activity_id\":8,\"comments\":\"c\"}}",
  )
}

///|
test "a create body carries custom fields as id and value pairs" {
  assert_eq(
    Create::new(hours=1.5, project_id=1, custom_fields=[
      { id: 1, value: Single("T-1"), },
      { id: 2, value: Multiple(["a", "b"]), },
    ])
    .to_body()
    .stringify(),
    "{\"time_entry\":{\"hours\":1.5,\"project_id\":1,\"custom_fields\":[{\"id\":1,\"value\":\"T-1\"},{\"id\":2,\"value\":[\"a\",\"b\"]}]}}",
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
    "{\"time_entry\":{\"custom_fields\":[{\"id\":1,\"value\":\"\"},{\"id\":2,\"value\":[]}]}}",
  )
}
