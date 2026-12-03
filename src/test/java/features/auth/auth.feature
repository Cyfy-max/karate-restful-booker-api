@auth
Feature: Authentication API

  Background:
    # the token is fetched once per JVM and reused by every scenario
    * def auth = callonce read('classpath:helpers/create-token.feature')
    * def token = auth.token

  @smoke @positive
  Scenario: The service is up and answering on the health endpoint
    Given url baseUrl + '/ping'
    When method get
    Then status 201

  @smoke @positive
  Scenario: Valid admin credentials return an access token
    Given url authUrl
    And header Content-Type = 'application/json'
    And request { username: '#(adminUser)', password: '#(adminPassword)' }
    When method post
    Then status 200
    And match responseType == 'json'
    And match response.token == '#string'
    And match response.token == '#? _ != null'

  @negative
  Scenario: Wrong credentials are rejected and no token is issued
    Given url authUrl
    And header Content-Type = 'application/json'
    And request { username: '#(adminUser)', password: 'definitely-not-the-password' }
    When method post
    Then status 200
    # known API quirk: the service answers 200 with a reason instead of 401
    # the exact map also proves that no token was issued
    And match response == { reason: 'Bad credentials' }

  @negative
  Scenario: An empty credential payload is rejected
    Given url authUrl
    And header Content-Type = 'application/json'
    And request {}
    When method post
    Then status 200
    And match response == { reason: 'Bad credentials' }

  @documentation
  Scenario: The booking collection is not protected by the token
    Given url bookingUrl
    When method get
    Then status 200
    # documented behaviour of the service: the read endpoints are open, they
    # answer the same way with an invalid token. this scenario fails as soon
    # as the service starts protecting the endpoint, which is the signal that
    # the authentication coverage has to be extended
    Given url bookingUrl
    And header Authorization = 'not-a-real-token'
    When method get
    Then status 200
    And match responseType == 'json'
