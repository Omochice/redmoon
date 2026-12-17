///|
async test "versions go through create, list, show, update and delete" {
  let redmine = @livetest.redmine()
  for
    project in [
      @redmine.ProjectRef::Identifier("demo"),
      @redmine.ProjectRef::Id(1),
    ] {
    let name = "redmoon version \{@async.now()}"
    let created = redmine
      |> @versions.create(
        project,
        @versions.Create::new(
          name~,
          description="made by a test",
          status=Open,
          due_date="2030-01-31",
          sharing=Descendants,
        ),
      )
    defer @livetest.cleanup(() => redmine |> @versions.delete(created.id))
    assert_eq(created.name, name)
    assert_eq(created.due_date, Some("2030-01-31"))
    assert_eq(created.sharing, Descendants)
    assert_true(
      (redmine |> @versions.list(project)).any(fn(v) { v.id == created.id }),
    )
    redmine
    |> @versions.update(
      created.id,
      @versions.Update::new(description=Set("changed"), status=Locked),
    )
    let shown = redmine |> @versions.show(created.id)
    assert_eq(shown.description, Some("changed"))
    assert_eq(shown.status, Locked)
    assert_eq(shown.name, name)
    redmine |> @versions.delete(created.id)
    try redmine |> @versions.show(created.id) catch {
      Response(status~, ..) => assert_eq(status, 404)
      _ => fail("expected Response")
    } noraise {
      _ => fail("the deleted version is still shown")
    }
  }
}

///|
async test "a missing version raises Response 404" {
  let redmine = @livetest.redmine()
  try redmine |> @versions.show(0) catch {
    Response(status~, ..) => assert_eq(status, 404)
    _ => fail("expected Response")
  } noraise {
    _ => fail("expected an error")
  }
}

///|
async test "a version's due date is cleared on update" {
  let redmine = @livetest.redmine()
  let created = redmine
    |> @versions.create(
      Identifier("demo"),
      @versions.Create::new(
        name="redmoon version due \{@async.now()}",
        due_date="2030-01-31",
      ),
    )
  defer @livetest.cleanup(() => redmine |> @versions.delete(created.id))
  assert_eq(created.due_date, Some("2030-01-31"))
  redmine |> @versions.update(created.id, @versions.Update::new(due_date=Clear))
  assert_eq((redmine |> @versions.show(created.id)).due_date, None)
}

///|
async test "a version custom field is set on create and emptied on update" {
  let redmine = @livetest.redmine()
  let codename = @livetest.seeded_custom_field(redmine, "redmoon Codename")
  let created = redmine
    |> @versions.create(
      Identifier("demo"),
      @versions.Create::new(name="redmoon version codename \{@async.now()}", custom_fields=[
        { id: codename, value: Single("Apollo"), },
      ]),
    )
  defer @livetest.cleanup(() => redmine |> @versions.delete(created.id))
  assert_eq(
    shown_custom_value(
      (redmine |> @versions.show(created.id)).custom_fields,
      codename,
    ),
    Some(Single("Apollo")),
  )
  redmine
  |> @versions.update(
    created.id,
    @versions.Update::new(custom_fields=[{ id: codename, value: Single(""), }]),
  )
  assert_eq(
    shown_custom_value(
      (redmine |> @versions.show(created.id)).custom_fields,
      codename,
    ),
    Some(Single("")),
  )
}

///|
fn shown_custom_value(
  fields : Array[@redmine.CustomField]?,
  id : Int32,
) -> @redmine.CustomFieldValue? raise {
  guard fields.unwrap_or([]).iter().find_first(f => f.id == id) is Some(field) else {
    fail("custom field \{id} is missing")
  }
  field.value
}
