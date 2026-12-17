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
async test "a version custom field is set on create and emptied on update" {
  let redmine = @livetest.redmine()
  let probe = redmine
    |> @versions.create(
      Identifier("demo"),
      @versions.Create::new(name="redmoon version probe \{@async.now()}"),
    )
  defer @livetest.cleanup(() => redmine |> @versions.delete(probe.id))
  // A version lists every version custom field, unset ones included,
  // so the probe reveals the seeded field's id without the administrator-only listing.
  guard probe.custom_fields
    .unwrap_or([])
    .search_by(field => field.name == "redmoon Codename")
    is Some(index) else {
    fail("redmoon Codename is not seeded; run `task redmine:seed`")
  }
  let codename = probe.custom_fields.unwrap()[index].id
  let created = redmine
    |> @versions.create(
      Identifier("demo"),
      @versions.Create::new(name="redmoon version codename \{@async.now()}", custom_fields=[
        { id: codename, value: Single("Apollo"), },
      ]),
    )
  defer @livetest.cleanup(() => redmine |> @versions.delete(created.id))
  assert_eq(
    shown_codename(redmine, created.id, codename),
    Some(Single("Apollo")),
  )
  redmine
  |> @versions.update(
    created.id,
    @versions.Update::new(custom_fields=[{ id: codename, value: Single(""), }]),
  )
  assert_eq(shown_codename(redmine, created.id, codename), Some(Single("")))
}

///|
async fn shown_codename(
  redmine : @redmine.Redmine,
  id : Int32,
  field : Int32,
) -> @redmine.CustomFieldValue? {
  let shown = redmine |> @versions.show(id)
  guard shown.custom_fields.unwrap_or([]).search_by(f => f.id == field)
    is Some(index) else {
    fail("custom field \{field} missing from version \{id}")
  }
  shown.custom_fields.unwrap()[index].value
}
