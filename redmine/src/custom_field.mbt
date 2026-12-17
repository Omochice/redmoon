///|
/// A custom field as it appears on a resource that carries one.
#derive(FromJson, ToJson, Eq, Debug)
pub(all) struct CustomField {
  id : Int32
  name : String
  value : CustomFieldValue?
  multiple : Bool?
}

///|
pub extend CustomField with @json.FromJson::{from_json}

///|
pub extend CustomField with ToJson::{to_json}

///|
pub extend CustomField with Eq::{equal, not_equal}

///|
pub extend CustomField with @debug.Debug::{to_repr}
