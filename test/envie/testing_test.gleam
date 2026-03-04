import envie
import envie/testing
import gleeunit/should

// ---------------------------------------------------------------------------
// with_env
// ---------------------------------------------------------------------------

pub fn with_env_sets_vars_test() {
  testing.with_env([#("TEST_WE_1", "val1"), #("TEST_WE_2", "val2")], fn() {
    envie.get("TEST_WE_1") |> should.equal(Ok("val1"))
    envie.get("TEST_WE_2") |> should.equal(Ok("val2"))
  })
}

pub fn with_env_restores_original_test() {
  envie.set("RESTORE_ME", "original")

  testing.with_env([#("RESTORE_ME", "changed")], fn() {
    envie.get("RESTORE_ME") |> should.equal(Ok("changed"))
  })

  envie.get("RESTORE_ME") |> should.equal(Ok("original"))
  envie.unset("RESTORE_ME")
}

pub fn with_env_restores_missing_test() {
  // Make sure the var does not exist before the test
  envie.unset("NEVER_SET_99")

  testing.with_env([#("NEVER_SET_99", "temp")], fn() {
    envie.get("NEVER_SET_99") |> should.equal(Ok("temp"))
  })

  envie.get("NEVER_SET_99") |> should.equal(Error(Nil))
}

// ---------------------------------------------------------------------------
// isolated
// ---------------------------------------------------------------------------

pub fn isolated_clears_env_test() {
  envie.set("ISO_CHECK", "value")

  testing.isolated(fn() { envie.get("ISO_CHECK") |> should.equal(Error(Nil)) })

  // Restored after test
  envie.get("ISO_CHECK") |> should.equal(Ok("value"))
  envie.unset("ISO_CHECK")
}

// ---------------------------------------------------------------------------
// with_dotenv_content
// ---------------------------------------------------------------------------

pub fn with_dotenv_content_test() {
  testing.with_dotenv_content("DC_A=1\nDC_B=2", fn() {
    envie.get("DC_A") |> should.equal(Ok("1"))
    envie.get("DC_B") |> should.equal(Ok("2"))
  })

  // Cleaned up
  envie.get("DC_A") |> should.equal(Error(Nil))
  envie.get("DC_B") |> should.equal(Error(Nil))
}
