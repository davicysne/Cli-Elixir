defmodule AgendaCli.ContactsTest do
  use ExUnit.Case

  alias AgendaCli.Contacts

  test "busca contato por nome de forma case-insensitive e parcial" do
    contacts = [
      %Contacts{id: 1, name: "Ana Lima", company: "Acme", phone: "85912345678", email: "ana@acme.com"},
      %Contacts{id: 2, name: "José Silva", company: "Acme", phone: "11999999999", email: "jose@gmail.com"}
    ]

    result = Contacts.search(contacts, {:name, "ana"})

    assert [%Contacts{id: 1}] = result
  end

  test "edita apenas os campos informados" do
    contacts = [
      %Contacts{id: 1, name: "Ana Lima", company: "Acme", phone: "85", email: "ana@acme.com"}
    ]

    {:ok, updated_contacts} = Contacts.edit(contacts, 1, %{phone: "85912345678"})

    assert [%Contacts{phone: "85912345678", name: "Ana Lima"}] = updated_contacts
  end

  test "remove contato pelo id" do
    contacts = [
      %Contacts{id: 1, name: "Ana", company: "Acme", phone: "85", email: "ana@acme.com"}
    ]

    {:ok, updated_contacts} = Contacts.delete(contacts, 1)

    assert updated_contacts == []
  end
end