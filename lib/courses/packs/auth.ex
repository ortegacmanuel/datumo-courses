defmodule Courses.Packs.Auth do
  @moduledoc """
  The app's hooks for the pack datumo.auth (`Datumo.Auth`): who may
  register an account, and which passwords are too common here.

  Anyone may sign up (`/sign-up`): an account is a student
  (`Courses.Identity`).
  """

  @common ~w(password123456 123456789012345 qwertyuiopasdfg coursescourses1)

  @doc "Anyone registers their own account; an administrator and the app's code (seeds) too."
  def may_register?(_registered_by, _email), do: true

  @doc "Too common for this app: a short list, and the email itself."
  def weak_password?(password, email),
    do:
      String.downcase(password) in @common or String.downcase(password) == String.downcase(email)
end
