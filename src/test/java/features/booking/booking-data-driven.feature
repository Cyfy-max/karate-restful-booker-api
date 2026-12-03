@booking @data-driven
Feature: Booking creation driven by test data

  Background:
    * def payloads = read('classpath:data/booking-payloads.json')
    # values coming from an Examples table are always strings, the API expects
    # real numbers and booleans, so they are converted once here
    * def expectedTotalPrice = +totalprice
    * def expectedDepositPaid = depositpaid == 'true'

  @positive
  Scenario Outline: A valid payload from the data file is accepted and can be read back
    Given url bookingUrl
    And header Content-Type = 'application/json'
    And request payloads[payloadKey]
    When method post
    Then status 200
    And match response.bookingid == '#number'
    And match response.booking.firstname == firstname
    And match response.booking.lastname == lastname
    And match response.booking.totalprice == expectedTotalPrice
    And match response.booking.depositpaid == expectedDepositPaid
    And match response.booking.bookingdates.checkin == checkin
    And match response.booking.bookingdates.checkout == checkout

    * def bookingId = response.bookingid

    Given url bookingUrl + '/' + bookingId
    When method get
    Then status 200
    And match response.firstname == firstname
    And match response.bookingdates.checkin == checkin

    Examples:
      | payloadKey     | firstname | lastname    | totalprice | depositpaid | checkin    | checkout   |
      | valid          | Jim       | Brown      | 111        | true        | 2024-01-01 | 2024-01-05 |
      | validPremium   | Alice     | Wonderland | 499        | true        | 2025-06-01 | 2025-06-10 |
      | validLongStay  | Marco     | Rossi      | 275        | false       | 2025-09-10 | 2025-10-10 |

  @positive
  Scenario Outline: An inline payload table is stored as it is sent
    Given url bookingUrl
    And header Content-Type = 'application/json'
    And request
      """
      {
        firstname: '#(firstname)',
        lastname: '#(lastname)',
        totalprice: #(expectedTotalPrice),
        depositpaid: #(expectedDepositPaid),
        bookingdates: { checkin: '#(checkin)', checkout: '#(checkout)' }
      }
      """
    When method post
    Then status 200
    And match response.bookingid == '#number'
    And match response.booking.firstname == firstname
    And match response.booking.totalprice == expectedTotalPrice
    And match response.booking.depositpaid == expectedDepositPaid

    Examples:
      | firstname | lastname | totalprice | depositpaid | checkin    | checkout   |
      | Ethan     | Hunt     | 180        | true        | 2025-02-01 | 2025-02-04 |
      | Nina      | Patel    | 95         | false       | 2025-03-11 | 2025-03-13 |
      | Omar      | Diaz     | 320        | true        | 2025-04-20 | 2025-04-27 |
