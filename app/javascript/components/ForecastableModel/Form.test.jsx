import React from "react";
import { shallow } from "enzyme";
import ForecastableModelForm from "./Form";
import axios from "axios";

jest.useFakeTimers("legacy");

jest.mock("axios", () => {
  return {
    get: jest.fn((_url, _body) => {
      return new Promise((resolve) => {
        resolve({ data: ["#e43d1c", "#eb6c23"] });
      });
    }),
  };
});

test("Page requests interval colors everytime an interval is added.", () => {
  const form = shallow(<ForecastableEntityForm />);
  form.find("#add-interval-button").simulate("click");

  expect(axios.get).toHaveBeenCalled();
});

test("Intervals add when add interval button is clicked.", () => {
  const form = shallow(<ForecastableEntityForm />);

  expect(form.find(".interval-form").length).toBe(1);

  form.find("#add-interval-button").simulate("click");

  expect(form.find(".interval-form").length).toBe(2);
});
