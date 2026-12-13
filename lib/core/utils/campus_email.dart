bool isValidCampusEmail(String email) {
  return RegExp(r'^[0-9]{10}_[A-Za-z][A-Za-z0-9]*@student\.unand\.ac\.id$')
      .hasMatch(email);
}
