-- v1.2  Puts OAuth2 on the sharing API. Always run this in production.
-- The demo leaves it out so people can open the link and see the result.
--
-- After this, a call without a token gets a 401. The catalogue stays open.
-- Create a client for each system that calls the API, and give it this role:
--   ords_security.register_client and ords_security.grant_client_role
-- Keep the client secret out of this repo.

declare
  l_roles     owa.vc_arr;
  l_patterns  owa.vc_arr;
begin
  ords.create_role(p_role_name => 'sharing_reader');

  l_roles(1)    := 'sharing_reader';
  l_patterns(1) := '/data-requests/v1/sharing/*';

  ords.define_privilege (
    p_privilege_name => 'data.requests.sharing',
    p_roles          => l_roles,
    p_patterns       => l_patterns,
    p_label          => 'Read sharing data',
    p_description    => 'See who is using which dataset, and until when'
  );

  commit;
end;
/
