package io.github.ieperen3039.ngn.UserInterface.Components;

import java.util.ArrayList;
import java.util.List;
import java.util.function.Consumer;

import io.github.ieperen3039.ngn.UserInterface.LayoutManagers.ListLayoutManager;
import io.github.ieperen3039.ngn.UserInterface.SComponentProperties;

/**
 * a row/column of toggle buttons, of which always exactly one is active
 * @author Geert van Ieperen created on 21-2-2020.
 */
public class SExclusiveButtonRow extends SComposite {
    private List<Consumer<Integer>> selectionListeners;
    private List<Consumer<Integer>> deselectionListeners;
    private List<Consumer<Integer>> switchListeners;

    private final List<SToggleButton> buttons = new ArrayList<>();
    private int selectedIndex = -1;

    /**
     * creates a row of buttons that display the given texts. There will be {@code elements.length} buttons, regardless
     * of the contents of elements. If {@code elements} contains null elements, the buttons will have no text.
     * @param horizontal if true, buttons are positioned in a row. if false, buttons are stacked in a column
     * @param elements   the names of the buttons. There will be as much buttons as names.
     */
    public SExclusiveButtonRow(boolean horizontal, String... elements) {
        this(horizontal, new SComponentProperties(0, 0, horizontal, !horizontal), elements);
    }

    /**
     * creates a row of buttons that display the given texts. There will be {@code elements.length} buttons, regardless
     * of the contents of elements. If {@code elements} contains null elements, those buttons will have no text.
     * @param horizontal       if true, buttons are positioned in a row. if false, buttons are stacked in a column
     * @param elements         the names of the buttons. There will be as much buttons as names.
     */
    public SExclusiveButtonRow(boolean horizontal, SComponentProperties buttonProperties, String... elements) {
        super(new SContainer.GhostContainer(new ListLayoutManager(horizontal)));

        selectionListeners = new ArrayList<>();
        deselectionListeners = new ArrayList<>();
        switchListeners = new ArrayList<>();

        for (int i = 0; i < elements.length; i++) {
            SToggleButton button = getToggleButton(buttonProperties, elements, i);
            buttons.add(button);
            add(button);
        }
    }

    private SToggleButton getToggleButton(SComponentProperties buttonProperties, String[] elements, int index) {
        String label = elements[index] == null ? "" : elements[index];
        SToggleButton button = new SToggleButton(label, buttonProperties) {
            @Override // override to ignore deselection by click
            public void onClick(int button, int xSc, int ySc) {
                if (!isActive()) super.onClick(button, xSc, ySc);
            }

            @Override // override to ignore deselection by click
            public void onRelease(int button) {
                if (!isActive()) super.onRelease(button);
            }
        };

        button.addStateChangeListener((s) -> select(s, button, index));
        return button;
    }

    /**
     * Adds a listener that is activated when any of the button is set to active. The index passed to the listener is
     * the index of the button as given in the constructor.
     * @param listener receives the index of the selected button.
     * @return this
     */
    public SExclusiveButtonRow addSelectionListener(Consumer<Integer> listener) {
        selectionListeners.add(listener);
        if (selectedIndex >= 0)
            listener.accept(selectedIndex);
        return this;
    }

    /**
     * Adds a listener that is activated when any of the buttons deactivates. The listener receives the index of the button
     * that is deactivated, as given in the constructor.
     * @param listener receives the index of the deselected button.
     * @return this
     */
    public SExclusiveButtonRow addDeselectionListener(Consumer<Integer> listener) {
        deselectionListeners.add(listener);
        return this;
    }

    /**
     * Adds a listener that is activated when the selection is changed. The listener receives the index of the new selected button, 
     * as given in the constructor, or null if the previous selection was toggled (such that no button is selected).
     * @param listener receives the index of the selected button.
     * @return this
     */
    public SExclusiveButtonRow addSwitchListener(Consumer<Integer> listener) {
        switchListeners.add(listener);
        return this;
    }

    /**
     * Activates the button of the given index, deactivating the previously selected button. Listeners are only
     * notified if the selection changes.
     * @param index the index of the button as given in the constructor
     */
    public void setSelected(int index) {
        buttons.get(index).setActive(true);
    }

    /** @return the index of the selected button as given in the constructor, or -1 if no button is selected */
    public int getSelectedIndex() {
        return selectedIndex;
    }

    private void select(boolean toActive, SToggleButton elt, int index) {
        assert buttons.get(index) == elt;

        if (toActive) {
            SToggleButton previousButton = buttons.get(selectedIndex);
            selectedIndex = index;

            // this also recursively calls a select(false, ...) for this button
            if (previousButton != null)
                previousButton.setActive(false);

            selectionListeners.forEach(c -> c.accept(index));
            switchListeners.forEach(c -> c.accept(index));
        } else if (selectedIndex == index) {
            selectedIndex = -1;
            switchListeners.forEach(c -> c.accept(null));
            deselectionListeners.forEach(c -> c.accept(index));
        } else {
            deselectionListeners.forEach(c -> c.accept(index));
        }
    }
}
