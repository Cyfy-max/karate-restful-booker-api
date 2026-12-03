Feature: Create Auth Token

  # This helper is not picked up by the test runner, it lives outside the
  # `features` folder on purpose. It is executed through `callonce`, which
  # caches the result for the lifetime of the JVM, so the authentication
  # endpoint is hit exactly once per test run instead of once per scenario.
  #
  #   * def auth = callonce read('classpath:helpers/create-token.feature')
  #   * def token = auth.token

  Scenario: Authenticate with the admin credentials and return a token
    Given url authUrl
    And header Content-Type = 'application/json'
    And request { username: '#(adminUser)', password: '#(adminPassword)' }
    When method post
    Then status 200
    And match responseType == 'json'
    And match response.token == '#string'
    And match response.token == '#? _ != null'
    * def token = response.token
