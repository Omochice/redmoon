///|
struct FakeVersions {
  log : CallLog
  created : Array[(String, @versions.Create)]
  updated : Array[(Int32, @versions.Update)]
}

///|
fn FakeVersions::new(failure? : @redmine.RedmineError) -> FakeVersions {
  { log: CallLog::new(failure?), created: [], updated: [], }
}

///|
fn fake_version(name : String) -> @versions.Version {
  {
    id: 7,
    project: { id: 1, name: "Demo", },
    name,
    description: None,
    status: Open,
    due_date: Some("2026-12-31"),
    sharing: None,
    wiki_page_title: None,
    created_on: "2026-01-01T00:00:00Z",
    updated_on: "2026-01-02T00:00:00Z",
    custom_fields: None,
  }
}

///|
impl VersionPort for FakeVersions with fn list_versions(self, project) {
  self.log.record("list \{project_label(project)}")
  [fake_version("v1")]
}

///|
impl VersionPort for FakeVersions with fn show_version(self, id) {
  self.log.record("show \{id}")
  fake_version("v1")
}

///|
impl VersionPort for FakeVersions with fn create_version(
  self,
  project,
  attributes,
) {
  self.log.record("create \{project_label(project)}")
  self.created.push((project_label(project), attributes))
  fake_version(attributes.name)
}

///|
impl VersionPort for FakeVersions with fn update_version(self, id, attributes) {
  self.log.record("update \{id}")
  self.updated.push((id, attributes))
}

///|
impl VersionPort for FakeVersions with fn delete_version(self, id) {
  self.log.record("delete \{id}")
}

///|
fn versions_tools(fake : FakeVersions, mode~ : Mode = Full) -> Array[@mcp.Tool] {
  [versions_tool(fake, mode)]
}

///|
async test "list and show reach their port methods" {
  let fake = FakeVersions::new()
  let tools = versions_tools(fake)
  let listed = call_tool(tools, "redmine_versions", {
    "list": { "project_id": "demo" },
  })
  assert_eq(listed.is_error, false)
  assert_eq(
    listed.text,
    "[{\"id\":7,\"project\":{\"id\":1,\"name\":\"Demo\"},\"name\":\"v1\",\"status\":\"open\",\"due_date\":\"2026-12-31\",\"sharing\":\"none\",\"created_on\":\"2026-01-01T00:00:00Z\",\"updated_on\":\"2026-01-02T00:00:00Z\"}]",
  )
  let shown = call_tool(tools, "redmine_versions", { "show": { "id": 7 } })
  assert_true(shown.text.contains("\"name\":\"v1\""))
  assert_eq(fake.log.calls, ["list demo", "show 7"])
}

///|
async test "create maps every argument and answers the created version" {
  let fake = FakeVersions::new()
  let called = call_tool(versions_tools(fake), "redmine_versions", {
    "create": {
      "project_id": 1,
      "name": "Sprint",
      "description": "d",
      "status": "locked",
      "due_date": "2026-12-31",
      "sharing": "tree",
      "wiki_page_title": "Sprint plan",
    },
  })
  assert_eq(called.is_error, false)
  assert_true(called.text.contains("\"name\":\"Sprint\""))
  assert_eq(fake.created, [
    (
      "1",
      @versions.Create::new(
        name="Sprint",
        description="d",
        status=Locked,
        due_date="2026-12-31",
        sharing=Tree,
        wiki_page_title="Sprint plan",
      ),
    ),
  ])
}

///|
async test "create with only a name leaves the rest unset" {
  let fake = FakeVersions::new()
  ignore(
    call_tool(versions_tools(fake), "redmine_versions", {
      "create": { "project_id": "demo", "name": "Sprint" },
    }),
  )
  assert_eq(fake.created, [("demo", @versions.Create::new(name="Sprint"))])
}

///|
async test "update maps the supplied arguments and answers ok" {
  let fake = FakeVersions::new()
  let tools = versions_tools(fake)
  let called = call_tool(tools, "redmine_versions", {
    "update": {
      "id": 7,
      "name": "Renamed",
      "status": "closed",
      "sharing": "system",
    },
  })
  assert_eq(called.is_error, false)
  assert_eq(called.text, "{\"ok\":true}")
  assert_eq(fake.updated, [
    (7, @versions.Update::new(name="Renamed", status=Closed, sharing=System)),
  ])
}

///|
async test "update maps every argument, setting the ones Redmine can empty" {
  let fake = FakeVersions::new()
  let called = call_tool(versions_tools(fake), "redmine_versions", {
    "update": {
      "id": 7,
      "name": "Sprint",
      "description": "d",
      "status": "locked",
      "due_date": "2026-12-31",
      "sharing": "tree",
      "wiki_page_title": "Sprint plan",
    },
  })
  assert_eq(called.text, "{\"ok\":true}")
  assert_eq(fake.updated, [
    (
      7,
      @versions.Update::new(
        name="Sprint",
        description=Set("d"),
        status=Locked,
        due_date=Set("2026-12-31"),
        sharing=Tree,
        wiki_page_title=Set("Sprint plan"),
      ),
    ),
  ])
}

///|
async test "update clears the fields Redmine can empty when they are null" {
  let fake = FakeVersions::new()
  let called = call_tool(versions_tools(fake), "redmine_versions", {
    "update": {
      "id": 7,
      "description": null,
      "due_date": null,
      "wiki_page_title": null,
    },
  })
  assert_eq(called.text, "{\"ok\":true}")
  assert_eq(fake.updated, [
    (
      7,
      @versions.Update::new(
        description=Clear,
        due_date=Clear,
        wiki_page_title=Clear,
      ),
    ),
  ])
}

///|
async test "create rejects null for the fields only update can clear" {
  for field in ["description", "due_date", "wiki_page_title"] {
    let arguments : Map[String, Json] = { "project_id": 1, "name": "Sprint" }
    arguments[field] = Json::null()
    let text = rejected_version({ "create": Json::object(arguments) })
    assert_true(text.contains("invalid arguments: create.\{field}"), msg=text)
  }
}

///|
async test "versions: delete answers ok" {
  let fake = FakeVersions::new()
  let called = call_tool(versions_tools(fake), "redmine_versions", {
    "delete": { "id": 7 },
  })
  assert_eq(called.text, "{\"ok\":true}")
  assert_eq(fake.log.calls, ["delete 7"])
}

///|
async test "versions: validation reports the exact message for each rule" {
  let tools = versions_tools(FakeVersions::new())
  let cases : Array[(Json, String)] = [
    (
      { "create": { "project_id": 1 } },
      "invalid arguments: create.name: is required",
    ),
    (
      { "create": { "project_id": 1, "name": "n", "status": "done" } },
      "invalid arguments: create.status: must be one of `open`, `locked` and `closed`",
    ),
    (
      { "create": { "project_id": 1, "name": "n", "sharing": "all" } },
      "invalid arguments: create.sharing: must be one of `none`, `descendants`, `hierarchy`, `tree` and `system`",
    ),
    (
      { "create": { "project_id": 1, "name": "n", "due_date": "2026-02-30" } },
      "invalid arguments: create.due_date: must be a date in the form YYYY-MM-DD",
    ),
    (
      { "update": { "id": 0 } },
      "invalid arguments: update.id: must be at least 1",
    ),
    (
      { "show": { "id": 1, "name": "x" } },
      "invalid arguments: show.name: unknown field",
    ),
    (
      { "list": { "project_id": "a b" } },
      "invalid arguments: list.project_id: no alternative matched: expected an integer; must not contain whitespace",
    ),
    (
      { "list": { "project_id": "" } },
      "invalid arguments: list.project_id: no alternative matched: expected an integer; must not contain whitespace",
    ),
  ]
  for entry in cases {
    let called = call_tool(tools, "redmine_versions", entry.0)
    assert_eq(called.is_error, true)
    assert_true(
      called.text.contains(entry.1),
      msg="\{called.text} lacks \{entry.1}",
    )
  }
}

///|
async test "versions: readonly mode makes the write actions unknown" {
  let fake = FakeVersions::new()
  let called = call_tool(
    versions_tools(fake, mode=Readonly),
    "redmine_versions",
    { "delete": { "id": 7 } },
  )
  assert_eq(
    called.text,
    "{\"status\":0,\"errors\":[\"invalid arguments: unknown action `delete`, one of `list` and `show`\"]}",
  )
  assert_eq(fake.log.calls, [])
}

///|
async test "versions: a Redmine failure becomes a failure payload" {
  let tools = versions_tools(
    FakeVersions::new(failure=Response(status=404, errors=["Not Found"])),
  )
  let requests : Array[Json] = [
    { "show": { "id": 7 } },
    { "delete": { "id": 7 } },
  ]
  for arguments in requests {
    let called = call_tool(tools, "redmine_versions", arguments)
    assert_eq(called.is_error, true)
    assert_eq(called.text, "{\"status\":404,\"errors\":[\"Not Found\"]}")
  }
}

///|

///|
async fn rejected_version(arguments : Json) -> String {
  let fake = FakeVersions::new()
  let called = call_tool(versions_tools(fake), "redmine_versions", arguments)
  assert_eq(called.is_error, true, msg="accepted \{arguments.stringify()}")
  assert_eq(fake.log.calls, [])
  called.text
}

///|
async test "a blank name is rejected on create and update" {
  assert_eq(
    rejected_version({ "create": { "project_id": 1, "name": " " } }),
    "{\"status\":0,\"errors\":[\"invalid arguments: create.name: must not be blank\"]}",
  )
  assert_eq(
    rejected_version({ "update": { "id": 7, "name": " " } }),
    "{\"status\":0,\"errors\":[\"invalid arguments: update.name: must not be blank\"]}",
  )
}

///|
async test "a name over 60 characters is rejected on create and update, as Redmine limits it" {
  let long = String::make(61, 'a')
  assert_eq(
    rejected_version({ "create": { "project_id": 1, "name": long } }),
    "{\"status\":0,\"errors\":[\"invalid arguments: create.name: must be at most 60 characters\"]}",
  )
  assert_eq(
    rejected_version({ "update": { "id": 7, "name": long } }),
    "{\"status\":0,\"errors\":[\"invalid arguments: update.name: must be at most 60 characters\"]}",
  )
}

///|
async test "a name of exactly 60 characters is accepted on create and update" {
  let fake = FakeVersions::new()
  let tools = versions_tools(fake)
  let name = String::make(60, 'a')
  let created = call_tool(tools, "redmine_versions", {
    "create": { "project_id": 1, "name": name },
  })
  assert_eq(created.is_error, false, msg=created.text)
  assert_eq(fake.created[0].1.name, name)
  let updated = call_tool(tools, "redmine_versions", {
    "update": { "id": 7, "name": name },
  })
  assert_eq(updated.is_error, false, msg=updated.text)
  assert_eq(fake.updated[0].1.name, Some(name))
}

///|
async test "a description over 255 characters is rejected on create and update" {
  let long = String::make(256, 'a')
  assert_eq(
    rejected_version({
      "create": { "project_id": 1, "name": "n", "description": long },
    }),
    "{\"status\":0,\"errors\":[\"invalid arguments: create.description: must be at most 255 characters\"]}",
  )
  assert_eq(
    rejected_version({ "update": { "id": 7, "description": long } }),
    "{\"status\":0,\"errors\":[\"invalid arguments: update.description: must be at most 255 characters\"]}",
  )
}

///|
async test "a description of exactly 255 characters is accepted on create and update" {
  let fake = FakeVersions::new()
  let tools = versions_tools(fake)
  let description = String::make(255, 'a')
  let created = call_tool(tools, "redmine_versions", {
    "create": { "project_id": 1, "name": "n", "description": description },
  })
  assert_eq(created.is_error, false, msg=created.text)
  assert_eq(fake.created[0].1.description, Some(description))
  let updated = call_tool(tools, "redmine_versions", {
    "update": { "id": 7, "description": description },
  })
  assert_eq(updated.is_error, false, msg=updated.text)
  assert_eq(fake.updated[0].1.description, Some(Set(description)))
}

///|
async test "a wiki_page_title over 255 characters is rejected on create and update" {
  let long = String::make(256, 'a')
  assert_eq(
    rejected_version({
      "create": { "project_id": 1, "name": "n", "wiki_page_title": long },
    }),
    "{\"status\":0,\"errors\":[\"invalid arguments: create.wiki_page_title: must be at most 255 characters\"]}",
  )
  assert_eq(
    rejected_version({ "update": { "id": 7, "wiki_page_title": long } }),
    "{\"status\":0,\"errors\":[\"invalid arguments: update.wiki_page_title: must be at most 255 characters\"]}",
  )
}

///|
async test "a wiki_page_title of exactly 255 characters is accepted on create and update" {
  let fake = FakeVersions::new()
  let tools = versions_tools(fake)
  let title = String::make(255, 'a')
  let created = call_tool(tools, "redmine_versions", {
    "create": { "project_id": 1, "name": "n", "wiki_page_title": title },
  })
  assert_eq(created.is_error, false, msg=created.text)
  assert_eq(fake.created[0].1.wiki_page_title, Some(title))
  let updated = call_tool(tools, "redmine_versions", {
    "update": { "id": 7, "wiki_page_title": title },
  })
  assert_eq(updated.is_error, false, msg=updated.text)
  assert_eq(fake.updated[0].1.wiki_page_title, Some(Set(title)))
}

///|
async test "create sends single-value and multi-value custom fields to the port" {
  let fake = FakeVersions::new()
  let called = call_tool(versions_tools(fake), "redmine_versions", {
    "create": {
      "project_id": 1,
      "name": "Sprint",
      "custom_fields": [
        { "id": 3, "value": "Apollo" },
        { "id": 4, "value": ["linux", "macos"] },
      ],
    },
  })
  assert_eq(called.is_error, false, msg=called.text)
  assert_eq(
    fake.created[0].1.custom_fields,
    Some([
      { id: 3, value: Single("Apollo"), },
      { id: 4, value: Multiple(["linux", "macos"]), },
    ]),
  )
}

///|
async test "create rejects a null custom field value, since only update empties a field" {
  assert_eq(
    rejected_version({
      "create": {
        "project_id": 1,
        "name": "Sprint",
        "custom_fields": [{ "id": 3, "value": null }],
      },
    }),
    "{\"status\":0,\"errors\":[\"invalid arguments: create.custom_fields.0.value: no alternative matched: expected a string; expected an array\"]}",
  )
}

///|
async test "update sends version custom fields as given, empty values included" {
  let fake = FakeVersions::new()
  let called = call_tool(versions_tools(fake), "redmine_versions", {
    "update": {
      "id": 7,
      "custom_fields": [
        { "id": 3, "value": "Apollo" },
        { "id": 4, "value": ["linux"] },
        { "id": 5, "value": "" },
        { "id": 6, "value": [] },
      ],
    },
  })
  assert_eq(called.text, "{\"ok\":true}")
  assert_eq(
    fake.updated[0].1.custom_fields,
    Some([
      { id: 3, value: Single("Apollo"), },
      { id: 4, value: Multiple(["linux"]), },
      { id: 5, value: Single(""), },
      { id: 6, value: Multiple([]), },
    ]),
  )
}

///|
async test "update empties a version custom field given null, sending the empty string Redmine reads as empty" {
  let fake = FakeVersions::new()
  let called = call_tool(versions_tools(fake), "redmine_versions", {
    "update": { "id": 7, "custom_fields": [{ "id": 3, "value": null }] },
  })
  assert_eq(called.text, "{\"ok\":true}")
  assert_eq(
    fake.updated[0].1.custom_fields,
    Some([{ id: 3, value: Single(""), }]),
  )
}

///|
async test "version custom_fields advertises that a version's show lists the ids, that values are text, and that only update empties one, with null" {
  let listing = list_tools(versions_tools(FakeVersions::new()))
  guard at(listing, ["tools"]) is [tool] else { fail("expected one tool") }
  for action in ["create", "update"] {
    guard at(tool, [
        "inputSchema", "properties", action, "properties", "custom_fields", "description",
      ])
      is String(text) else {
      fail("no description on \{action}")
    }
    assert_true(text.contains("`show` on a version"), msg=text)
    assert_true(text.contains("`\"3\"`"), msg=text)
    assert_eq(text.contains("`null` empties"), action == "update", msg=text)
  }
}

///|
async test "tools/list advertises the versions tool in full mode" {
  let listed = list_tools(versions_tools(FakeVersions::new()))
  inspect(
    listed.stringify(),
    content=(
      #|{"tools":[{"name":"redmine_versions","description":"Create, read, update, and delete Redmine project versions (milestones).\nPass exactly one key, the operation name, whose value is an object of that operation's arguments: `{\"<operation>\": {...}}`.","inputSchema":{"type":"object","properties":{"list":{"type":"object","properties":{"project_id":{"anyOf":[{"type":"integer","minimum":1},{"type":"string","pattern":"^\\S+$"}],"description":"Numeric project id, or the project identifier from a Redmine URL (the <identifier> in /projects/<identifier>/...)."}},"required":["project_id"],"additionalProperties":false},"show":{"type":"object","properties":{"id":{"type":"integer","minimum":1}},"required":["id"],"additionalProperties":false},"create":{"type":"object","properties":{"project_id":{"anyOf":[{"type":"integer","minimum":1},{"type":"string","pattern":"^\\S+$"}],"description":"Numeric project id, or the project identifier from a Redmine URL (the <identifier> in /projects/<identifier>/...)."},"name":{"type":"string","maxLength":60,"pattern":"\\S","description":"Name of the version, unique within its project."},"description":{"type":"string","maxLength":255,"description":"Free text shown on the version's page."},"status":{"type":"string","enum":["open","locked","closed"],"description":"`open` accepts new issues, `locked` refuses them while keeping the version listed, and `closed` ends it."},"due_date":{"type":"string","format":"date","description":"Day the version is due, as an ISO date (`YYYY-MM-DD`)."},"sharing":{"type":"string","enum":["none","descendants","hierarchy","tree","system"],"description":"Which other projects can assign issues to the version: `none`, the project's `descendants`, its `hierarchy` (ancestors and descendants), its whole `tree`, or `system` for every project."},"wiki_page_title":{"type":"string","maxLength":255,"description":"Title of the wiki page in the same project that the version links to."},"custom_fields":{"type":"array","items":{"type":"object","properties":{"id":{"type":"integer","minimum":1},"value":{"anyOf":[{"type":"string"},{"type":"array","items":{"type":"string"}}]}},"required":["id","value"],"additionalProperties":false},"description":"Custom field values, each naming its field by id; `show` on a version of the same project lists the fields and their ids under `custom_fields`. Every value is text, even for a number or checkbox field (`\"3\"`, `\"1\"` for checked), and a multi-value field takes an array of strings."}},"required":["project_id","name"],"additionalProperties":false},"update":{"type":"object","properties":{"id":{"type":"integer","minimum":1},"name":{"type":"string","maxLength":60,"pattern":"\\S","description":"Name of the version, unique within its project."},"description":{"anyOf":[{"type":"string","maxLength":255},{"type":"null"}],"description":"Free text shown on the version's page; `null` empties it."},"status":{"type":"string","enum":["open","locked","closed"],"description":"`open` accepts new issues, `locked` refuses them while keeping the version listed, and `closed` ends it."},"due_date":{"anyOf":[{"type":"string","format":"date"},{"type":"null"}],"description":"Day the version is due, as an ISO date (`YYYY-MM-DD`); `null` clears it."},"sharing":{"type":"string","enum":["none","descendants","hierarchy","tree","system"],"description":"Which other projects can assign issues to the version: `none`, the project's `descendants`, its `hierarchy` (ancestors and descendants), its whole `tree`, or `system` for every project."},"wiki_page_title":{"anyOf":[{"type":"string","maxLength":255},{"type":"null"}],"description":"Title of the wiki page in the same project that the version links to; `null` unlinks it."},"custom_fields":{"type":"array","items":{"type":"object","properties":{"id":{"type":"integer","minimum":1},"value":{"anyOf":[{"anyOf":[{"type":"string"},{"type":"array","items":{"type":"string"}}]},{"type":"null"}]}},"required":["id","value"],"additionalProperties":false},"description":"Custom field values, each naming its field by id; `show` on a version of the same project lists the fields and their ids under `custom_fields`. Every value is text, even for a number or checkbox field (`\"3\"`, `\"1\"` for checked), and a multi-value field takes an array of strings. `null` empties a field, and a field left out keeps its value."}},"required":["id"],"additionalProperties":false},"delete":{"type":"object","properties":{"id":{"type":"integer","minimum":1}},"required":["id"],"additionalProperties":false}},"minProperties":1,"maxProperties":1,"additionalProperties":false}}]}
    ),
  )
}

///|
async test "tools/list advertises the versions tool in readonly mode" {
  let listed = list_tools(versions_tools(FakeVersions::new(), mode=Readonly))
  inspect(
    listed.stringify(),
    content=(
      #|{"tools":[{"name":"redmine_versions","description":"List and show Redmine project versions (milestones).\nPass exactly one key, the operation name, whose value is an object of that operation's arguments: `{\"<operation>\": {...}}`.","inputSchema":{"type":"object","properties":{"list":{"type":"object","properties":{"project_id":{"anyOf":[{"type":"integer","minimum":1},{"type":"string","pattern":"^\\S+$"}],"description":"Numeric project id, or the project identifier from a Redmine URL (the <identifier> in /projects/<identifier>/...)."}},"required":["project_id"],"additionalProperties":false},"show":{"type":"object","properties":{"id":{"type":"integer","minimum":1}},"required":["id"],"additionalProperties":false}},"minProperties":1,"maxProperties":1,"additionalProperties":false}}]}
    ),
  )
}
