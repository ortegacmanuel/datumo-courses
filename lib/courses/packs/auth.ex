defmodule Courses.Packs.Auth do
  @moduledoc """
  The app's hooks for the pack datumo.auth (`Datumo.Auth`): who may
  register an account, and which passwords are too common here.
  """

  @common ~w(password123456 123456789012345 qwertyuiopasdfg coursescourses1)

  @doc "An administrator registers accounts; the app's own code (dev accounts, seeds) too."
  def may_register?(%{"system" => true}, _email), do: true
  def may_register?(%{"roles" => roles}, _email), do: "admin" in roles
  def may_register?(_registered_by, _email), do: false

  @doc "Too common for this app: a short list, and the email itself."
  def weak_password?(password, email),
    do:
      String.downcase(password) in @common or String.downcase(password) == String.downcase(email)
end
